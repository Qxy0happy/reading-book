"""Manifest loading and content.sqlite construction."""

from __future__ import annotations

import hashlib
import os
import sqlite3
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml

from .methods import (
    BANNED_MARKDOWN_MARKERS,
    MethodModuleDraft,
    load_methods,
    method_source_files,
)
from .model import PaperDraft, PassageDraft
from .sources.huangpishu import parse_jingbian_text
from .sources.jingjiang import parse_jingjiang_part_a
from .sources.questions import (
    ParsedQuestion,
    build_question_drafts,
    load_part_a_questions,
    range_for_text,
)

REPO_ROOT = Path(__file__).resolve().parents[3]
SCHEMA_PATH = Path(__file__).resolve().parents[2] / "config" / "content-schema.sql"
SUPPORTED_SCHEMA_VERSION = "3"
REQUIRED_METHOD_MODULE_KEYS = ("planning", "vocab", "reading", "cloze", "writing")


@dataclass(frozen=True)
class BuildResult:
    out_path: Path
    sha256: str
    paper_count: int
    passage_count: int
    paragraph_count: int
    sentence_count: int
    question_count: int
    question_option_count: int
    method_module_count: int
    method_document_count: int
    decision_wizard_count: int
    wizard_option_count: int
    issues: list[str]


def _resolve(path: str | Path) -> Path:
    candidate = Path(path)
    if candidate.is_absolute():
        return candidate
    cwd_candidate = (Path.cwd() / candidate).resolve()
    if cwd_candidate.exists():
        return cwd_candidate
    return (REPO_ROOT / candidate).resolve()


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


TITLE_SOURCES = {"heading", "source_note", "generated", "manual"}
TITLE_LENGTH_WARNING = 28


def _load_title_registry(path: Path, papers: list[PaperDraft]) -> dict[str, str]:
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise TypeError(f"title registry {path} must be a mapping")
    if data.get("schema") != 1:
        raise ValueError(
            f"title registry {path}: unsupported schema {data.get('schema')!r}"
        )
    entries = data.get("titles")
    if not isinstance(entries, dict):
        raise TypeError(f"title registry {path}: titles must be a mapping")

    expected = {passage.key for paper in papers for passage in paper.passages}
    missing = expected - entries.keys()
    extra = entries.keys() - expected
    if missing:
        raise ValueError(f"title registry {path}: missing keys {sorted(missing)}")
    if extra:
        raise ValueError(f"title registry {path}: unknown keys {sorted(extra)}")

    registry: dict[str, str] = {}
    for key in sorted(expected):
        entry = entries[key]
        if not isinstance(entry, dict):
            raise TypeError(f"title registry {path}: {key} must be a mapping")
        title = entry.get("title")
        source = entry.get("source")
        if not isinstance(title, str):
            raise TypeError(f"title registry {path}: {key}.title must be a string")
        if "\n" in title or "\r" in title:
            raise ValueError(f"title registry {path}: {key}.title contains a newline")
        normalized = " ".join(title.split())
        if not normalized or normalized in {".", "。"}:
            raise ValueError(
                f"title registry {path}: {key}.title is empty or a placeholder"
            )
        if source not in TITLE_SOURCES:
            raise ValueError(f"title registry {path}: {key}.source is {source!r}")
        registry[key] = normalized
    return registry


def _load_paper_questions(year: int, entry: Any) -> dict[int, ParsedQuestion] | None:
    """Load the ``questions`` block of one manifest paper."""
    if entry is None:
        return None
    if not isinstance(entry, dict):
        raise TypeError(f"{year}: questions must be a mapping")
    source_path = entry.get("source_path")
    if not isinstance(source_path, str) or not source_path.strip():
        raise ValueError(f"{year}: questions.source_path must be a path string")
    layout = str(entry.get("layout", "paper"))
    explanations: list[tuple[str | Path, str]] = []
    for item in entry.get("explanations", []) or []:
        if isinstance(item, str):
            explanations.append((_resolve(item), "zhutijiexi"))
            continue
        if not isinstance(item, dict) or not item.get("path"):
            raise ValueError(f"{year}: explanations entries need a path")
        explanations.append(
            (_resolve(item["path"]), str(item.get("source", "zhutijiexi")))
        )
    return load_part_a_questions(
        year,
        _resolve(source_path),
        layout=layout,
        explanation_sources=explanations,
    )


def load_manifest(manifest_path: str | Path) -> tuple[dict[str, Any], list[PaperDraft]]:
    path = _resolve(manifest_path)
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise TypeError(f"manifest {path} must be a mapping")

    papers: list[PaperDraft] = []
    for paper_entry in data.get("papers", []):
        year = int(paper_entry["year"])
        code = str(paper_entry.get("code", "english1"))
        title = paper_entry.get("title")
        passages: list[PassageDraft] = []
        display_order = 0
        parts = paper_entry.get("parts", {})
        for part in ("A", "B", "C"):
            part_entry = parts.get(part)
            if not part_entry:
                continue
            if part_entry.get("texts"):
                source = part_entry.get("source", "jingbian")
                source_path = _resolve(part_entry["source_path"])
                text_nos = [int(value) for value in part_entry["texts"]]
                if source == "jingjiang":
                    parsed = parse_jingjiang_part_a(source_path, year)
                    for passage in parsed:
                        if passage.text_no not in text_nos:
                            continue
                        display_order += 1
                        passage.display_order = display_order
                        passages.append(passage)
                elif source == "jingbian":
                    for text_no in text_nos:
                        display_order += 1
                        passages.append(
                            parse_jingbian_text(
                                source_path,
                                year,
                                text_no,
                                title_en=None,
                                display_order=display_order,
                            )
                        )
                else:
                    raise ValueError(
                        f"unsupported source {source!r} for {year} Part {part}"
                    )
                continue
            for passage_entry in part_entry.get("passages", []):
                display_order += 1
                source = passage_entry.get("source", "jingbian")
                if source != "jingbian":
                    raise ValueError(
                        f"unsupported source {source!r} for {year} Part {part}"
                    )
                source_path = _resolve(passage_entry["source_path"])
                text_no = int(passage_entry["text_no"]) if part == "A" else None
                if part == "A" and text_no is None:
                    raise ValueError(f"{year} Part A entry is missing text_no")
                passage = parse_jingbian_text(
                    source_path,
                    year,
                    text_no if text_no is not None else 1,
                    title_en=passage_entry.get("title_en"),
                    display_order=display_order,
                )
                if part != "A":
                    raise ValueError("skeleton builder currently supports Part A only")
                passages.append(passage)
        questions = _load_paper_questions(year, paper_entry.get("questions"))
        if questions is None:
            if data.get("sample") is not True:
                raise ValueError(f"manifest {path}: {year} has no questions config")
        else:
            problems: list[str] = []
            for passage in passages:
                if passage.part != "A" or passage.text_no is None:
                    continue
                drafts, passage_problems = build_question_drafts(
                    year, passage.text_no, questions
                )
                problems.extend(passage_problems)
                passage.questions = drafts
            if problems:
                raise ValueError(
                    f"manifest {path}: {year} Part A questions are incomplete: "
                    + "; ".join(problems)
                )
        papers.append(PaperDraft(year=year, code=code, title=title, passages=passages))
    if not papers:
        raise ValueError(f"manifest {path} has no papers")
    titles_path = data.get("titles")
    if titles_path is not None:
        if not isinstance(titles_path, str) or not titles_path.strip():
            raise TypeError(f"manifest {path}: titles must be a non-empty path string")
        registry_path = Path(titles_path)
        if not registry_path.is_absolute():
            registry_path = path.parent / registry_path
        registry = _load_title_registry(_resolve(registry_path), papers)
        for paper in papers:
            for passage in paper.passages:
                passage.title_zh = registry[passage.key]
    return data, papers


def _normalise(text_value: str | None) -> str:
    return " ".join((text_value or "").split())


def _insert_paper(conn: sqlite3.Connection, paper: PaperDraft) -> int:
    cursor = conn.execute(
        "INSERT INTO paper (year, code, title) VALUES (?, ?, ?)",
        (paper.year, paper.code, paper.title),
    )
    return int(cursor.lastrowid)


def _insert_passage(
    conn: sqlite3.Connection, paper_id: int, passage: PassageDraft
) -> int:
    cursor = conn.execute(
        """
        INSERT INTO passage (
          key, paper_id, part, text_no, title_zh, title_en, source_note,
          word_count, part_b_type, display_order
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            passage.key,
            paper_id,
            passage.part,
            passage.text_no,
            passage.title_zh,
            passage.title_en,
            passage.source_note,
            passage.word_count,
            passage.part_b_type,
            passage.display_order,
        ),
    )
    return int(cursor.lastrowid)


def _insert_paragraph(
    conn: sqlite3.Connection, passage_id: int, passage: PassageDraft
) -> tuple[int, int]:
    paragraph_count = 0
    sentence_count = 0
    for paragraph in passage.paragraphs:
        paragraph_key = f"{passage.key}-P{paragraph.ordinal:02d}"
        translation_status = "source" if paragraph.text_zh else "missing"
        cursor = conn.execute(
            """
            INSERT INTO paragraph (
              key, passage_id, ordinal, label, heading_en, heading_zh, speaker,
              text_en, text_zh, translation_source, translation_status
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                paragraph_key,
                passage_id,
                paragraph.ordinal,
                paragraph.label,
                paragraph.heading_en,
                paragraph.heading_zh,
                paragraph.speaker,
                paragraph.text_en,
                paragraph.text_zh,
                "huangpishu",
                translation_status,
            ),
        )
        paragraph_id = int(cursor.lastrowid)
        paragraph_count += 1
        for sentence in paragraph.sentences:
            sentence_count += 1
            conn.execute(
                """
                INSERT INTO sentence (
                  key, paragraph_id, ordinal, text_en, text_zh,
                  translation_source, translation_status, exam_no, confidence
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    f"{paragraph_key}-S{sentence.ordinal:02d}",
                    paragraph_id,
                    sentence.ordinal,
                    sentence.text_en,
                    sentence.text_zh,
                    "huangpishu",
                    "source" if sentence.text_zh else "missing",
                    None,
                    None,
                ),
            )
    return paragraph_count, sentence_count


def _insert_questions(
    conn: sqlite3.Connection, passage_id: int, passage: PassageDraft
) -> tuple[int, int]:
    question_count = 0
    option_count = 0
    for question in passage.questions:
        cursor = conn.execute(
            """
            INSERT INTO question (
              passage_id, number, stem_en, answer_key, explanation, explanation_source
            ) VALUES (?, ?, ?, ?, ?, ?)
            """,
            (
                passage_id,
                question.number,
                question.stem_en,
                question.answer_key,
                question.explanation,
                question.explanation_source,
            ),
        )
        question_id = int(cursor.lastrowid)
        question_count += 1
        for option in question.options:
            option_count += 1
            conn.execute(
                """
                INSERT INTO question_option (
                  question_id, option_key, ordinal, text_en
                ) VALUES (?, ?, ?, ?)
                """,
                (question_id, option.option_key, option.ordinal, option.text_en),
            )
    return question_count, option_count


def _insert_methods(
    conn: sqlite3.Connection, methods: list[MethodModuleDraft]
) -> tuple[int, int, int, int]:
    module_count = document_count = wizard_count = option_count = 0
    for module in methods:
        cursor = conn.execute(
            """
            INSERT INTO method_module (
              key, title, subtitle, tagline, author, source_note, source_list,
              scope_note, display_order
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                module.key,
                module.title,
                module.subtitle,
                module.tagline,
                module.author,
                module.source_note,
                module.source_list,
                module.scope_note,
                module.display_order,
            ),
        )
        module_id = int(cursor.lastrowid)
        module_count += 1
        for document in module.documents:
            conn.execute(
                """
                INSERT INTO method_document (
                  module_id, kind, key, title, summary, ordinal, markdown
                ) VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    module_id,
                    document.kind,
                    document.key,
                    document.title,
                    document.summary,
                    document.ordinal,
                    document.markdown,
                ),
            )
            document_count += 1
        wizard = module.wizard
        if wizard is None:
            raise ValueError(f"{module.key}: missing decision wizard")
        cursor = conn.execute(
            "INSERT INTO decision_wizard (module_id, prompt) VALUES (?, ?)",
            (module_id, wizard.prompt),
        )
        wizard_id = int(cursor.lastrowid)
        wizard_count += 1
        for option in wizard.options:
            conn.execute(
                """
                INSERT INTO wizard_option (
                  wizard_id, ordinal, label, result_title, result_body
                ) VALUES (?, ?, ?, ?, ?)
                """,
                (
                    wizard_id,
                    option.ordinal,
                    option.label,
                    option.result_title,
                    option.result_body,
                ),
            )
            option_count += 1
    return module_count, document_count, wizard_count, option_count


def build_content_db(
    manifest_path: str | Path,
    out_path: str | Path,
    *,
    app_assets_path: str | Path | None = None,
    methods_config_path: str | Path | None = None,
    skills_root: str | Path | None = None,
) -> BuildResult:
    manifest_file = _resolve(manifest_path)
    manifest, papers = load_manifest(manifest_file)
    methods = load_methods(methods_config_path, skills_root)
    out = _resolve(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    temp_path = out.with_name(out.name + ".tmp")
    if temp_path.exists():
        temp_path.unlink()

    schema = SCHEMA_PATH.read_text(encoding="utf-8")
    conn = sqlite3.connect(temp_path)
    try:
        conn.executescript(schema)
        conn.execute("PRAGMA foreign_keys = ON")
        source_path_set: set[Path] = set()
        for method_source in method_source_files(methods_config_path, skills_root):
            source_path_set.add(_resolve(method_source))
        for paper in manifest["papers"]:
            for part in paper.get("parts", {}).values():
                if part.get("source_path"):
                    source_path_set.add(_resolve(part["source_path"]))
                for entry in part.get("passages", []):
                    source_path_set.add(_resolve(entry["source_path"]))
            questions_entry = paper.get("questions")
            if isinstance(questions_entry, dict):
                if questions_entry.get("source_path"):
                    source_path_set.add(_resolve(questions_entry["source_path"]))
                for item in questions_entry.get("explanations", []) or []:
                    if isinstance(item, str):
                        source_path_set.add(_resolve(item))
                    elif isinstance(item, dict) and item.get("path"):
                        source_path_set.add(_resolve(item["path"]))
        titles_path = manifest.get("titles")
        if isinstance(titles_path, str) and titles_path.strip():
            registry_path = Path(titles_path)
            if not registry_path.is_absolute():
                registry_path = manifest_file.parent / registry_path
            source_path_set.add(_resolve(registry_path))
        source_paths = sorted(source_path_set)
        audit_basis = (
            manifest_file.read_bytes()
            + b"\0"
            + b"\0".join(path.read_bytes() for path in source_paths)
        )
        source_audit = hashlib.sha256(audit_basis).hexdigest()
        meta_rows = {
            "schema_version": SUPPORTED_SCHEMA_VERSION,
            "content_version": str(manifest["content_version"]),
            "generated_at": str(manifest["generated_at"]),
            "source_audit": source_audit,
        }
        if manifest.get("sample") is True:
            meta_rows["sample"] = "true"
        conn.executemany(
            "INSERT INTO meta (key, value) VALUES (?, ?)", meta_rows.items()
        )

        passage_count = paragraph_count = sentence_count = 0
        question_count = question_option_count = 0
        for paper in papers:
            paper_id = _insert_paper(conn, paper)
            for passage in paper.passages:
                passage_id = _insert_passage(conn, paper_id, passage)
                paragraphs, sentences = _insert_paragraph(conn, passage_id, passage)
                paragraph_count += paragraphs
                sentence_count += sentences
                questions, options = _insert_questions(conn, passage_id, passage)
                question_count += questions
                question_option_count += options
                passage_count += 1

        (
            method_module_count,
            method_document_count,
            decision_wizard_count,
            wizard_option_count,
        ) = _insert_methods(conn, methods)

        conn.execute("PRAGMA user_version = 3")
        conn.commit()
        integrity = conn.execute("PRAGMA integrity_check").fetchone()
        if not integrity or integrity[0] != "ok":
            raise ValueError(f"content database integrity_check failed: {integrity!r}")
    finally:
        conn.close()

    os.replace(temp_path, out)
    if app_assets_path is not None:
        asset_path = _resolve(app_assets_path)
        asset_path.parent.mkdir(parents=True, exist_ok=True)
        asset_path.write_bytes(out.read_bytes())

    title_warnings = [
        f"{passage.key}: title_zh has {len(passage.title_zh)} characters"
        for paper in papers
        for passage in paper.passages
        if passage.title_zh and len(passage.title_zh) > TITLE_LENGTH_WARNING
    ]
    issues = title_warnings + validate_content_db(out)
    return BuildResult(
        out_path=out,
        sha256=_sha256(out),
        paper_count=len(papers),
        passage_count=passage_count,
        paragraph_count=paragraph_count,
        sentence_count=sentence_count,
        question_count=question_count,
        question_option_count=question_option_count,
        method_module_count=method_module_count,
        method_document_count=method_document_count,
        decision_wizard_count=decision_wizard_count,
        wizard_option_count=wizard_option_count,
        issues=issues,
    )


def _validate_questions(
    conn: sqlite3.Connection,
    passage: sqlite3.Row,
    *,
    year: int,
    required: bool,
) -> list[str]:
    issues: list[str] = []
    questions = conn.execute(
        "SELECT * FROM question WHERE passage_id = ? ORDER BY number",
        (passage["id"],),
    ).fetchall()
    if not questions:
        if required:
            issues.append(f"{passage['key']}: no questions")
        return issues
    if passage["text_no"] is None:
        issues.append(f"{passage['key']}: questions on a passage without text_no")
        return issues
    expected_numbers = _expected_numbers(year, int(passage["text_no"]))
    numbers = [question["number"] for question in questions]
    if numbers != expected_numbers:
        issues.append(
            f"{passage['key']}: question numbers {numbers} != {expected_numbers}"
        )
    for question in questions:
        if question["stem_en"] is not None and not question["stem_en"].strip():
            issues.append(f"{passage['key']} q{question['number']}: empty stem_en")
        if question["answer_key"] not in {"A", "B", "C", "D"}:
            issues.append(f"{passage['key']} q{question['number']}: invalid answer_key")
        if question["explanation_source"] not in {None, "zhutijiexi", "huangpishu"}:
            issues.append(
                f"{passage['key']} q{question['number']}: invalid explanation_source"
            )
        if (
            question["explanation"] is None
            and question["explanation_source"] is not None
        ):
            issues.append(
                f"{passage['key']} q{question['number']}: explanation_source without explanation"
            )
        options = conn.execute(
            "SELECT * FROM question_option WHERE question_id = ? ORDER BY ordinal",
            (question["id"],),
        ).fetchall()
        keys = [option["option_key"] for option in options]
        if keys != ["A", "B", "C", "D"]:
            issues.append(
                f"{passage['key']} q{question['number']}: options {keys} != A-D"
            )
        if [option["ordinal"] for option in options] != [1, 2, 3, 4]:
            issues.append(
                f"{passage['key']} q{question['number']}: option ordinals are not 1-4"
            )
    return issues


def _expected_numbers(year: int, text_no: int) -> list[int]:
    low, high = range_for_text(year, text_no)
    return list(range(low, high + 1))


def _validate_methods(conn: sqlite3.Connection, tables: set[str]) -> list[str]:
    required_tables = {
        "method_module",
        "method_document",
        "decision_wizard",
        "wizard_option",
    }
    if not required_tables <= tables:
        return ["method tables are missing (schema v2 database?)"]
    issues: list[str] = []
    modules = conn.execute(
        "SELECT * FROM method_module ORDER BY display_order"
    ).fetchall()
    if not modules:
        issues.append("no method modules")
        return issues
    module_keys = {module["key"] for module in modules}
    for key in REQUIRED_METHOD_MODULE_KEYS:
        if key not in module_keys:
            issues.append(f"missing method module: {key}")
    for expected_order, module in enumerate(modules, start=1):
        prefix = f"method {module['key']}"
        if module["display_order"] != expected_order:
            issues.append(
                f"{prefix}: display_order {module['display_order']} != {expected_order}"
            )
        for field in (
            "title",
            "subtitle",
            "tagline",
            "author",
            "source_note",
            "scope_note",
        ):
            if not str(module[field] or "").strip():
                issues.append(f"{prefix}: empty {field}")
        documents = conn.execute(
            "SELECT * FROM method_document WHERE module_id = ? ORDER BY kind, ordinal",
            (module["id"],),
        ).fetchall()
        by_kind: dict[str, list[sqlite3.Row]] = {}
        for document in documents:
            kind = document["kind"]
            by_kind.setdefault(kind, []).append(document)
            doc_label = f"{prefix} {kind}/{document['key']}"
            if not document["title"].strip() or not document["markdown"].strip():
                issues.append(f"{doc_label}: empty title or markdown")
            for marker in BANNED_MARKDOWN_MARKERS:
                if marker in document["markdown"]:
                    issues.append(f"{doc_label}: contains banned marker {marker!r}")
        for kind in ("core", "cheatsheet", "glossary", "patterns"):
            if len(by_kind.get(kind, [])) != 1:
                issues.append(f"{prefix}: expected 1 {kind} document")
        chapters = by_kind.get("chapter", [])
        if not chapters:
            issues.append(f"{prefix}: no chapter documents")
        for expected_ordinal, chapter in enumerate(chapters, start=1):
            if chapter["ordinal"] != expected_ordinal:
                issues.append(
                    f"{prefix} {chapter['key']}: ordinal "
                    f"{chapter['ordinal']} != {expected_ordinal}"
                )
        wizards = conn.execute(
            "SELECT * FROM decision_wizard WHERE module_id = ?",
            (module["id"],),
        ).fetchall()
        if len(wizards) != 1:
            issues.append(f"{prefix}: expected 1 decision wizard, got {len(wizards)}")
            continue
        wizard = wizards[0]
        if not wizard["prompt"].strip():
            issues.append(f"{prefix}: empty wizard prompt")
        options = conn.execute(
            "SELECT * FROM wizard_option WHERE wizard_id = ? ORDER BY ordinal",
            (wizard["id"],),
        ).fetchall()
        if len(options) < 2:
            issues.append(f"{prefix}: wizard needs at least 2 options")
        for expected_ordinal, option in enumerate(options, start=1):
            if option["ordinal"] != expected_ordinal:
                issues.append(
                    f"{prefix} wizard option {option['ordinal']}: ordinal "
                    f"{option['ordinal']} != {expected_ordinal}"
                )
            for field in ("label", "result_title", "result_body"):
                if not str(option[field] or "").strip():
                    issues.append(
                        f"{prefix} wizard option {option['ordinal']}: empty {field}"
                    )
            for marker in BANNED_MARKDOWN_MARKERS:
                if marker in option["result_body"]:
                    issues.append(
                        f"{prefix} wizard option {option['ordinal']}: "
                        f"contains banned marker {marker!r}"
                    )
    return issues


def validate_content_db(db_path: str | Path) -> list[str]:
    """Validate the content contract invariants that the skeleton can produce."""
    path = _resolve(db_path)
    issues: list[str] = []
    conn = sqlite3.connect(path)
    conn.row_factory = sqlite3.Row
    try:
        integrity = conn.execute("PRAGMA integrity_check").fetchone()[0]
        if integrity != "ok":
            issues.append(f"integrity_check: {integrity}")
        user_version = conn.execute("PRAGMA user_version").fetchone()[0]
        if user_version != 3:
            issues.append(f"user_version: expected 3, got {user_version}")
        meta = {
            row["key"]: row["value"]
            for row in conn.execute("SELECT key, value FROM meta")
        }
        if meta.get("schema_version") != SUPPORTED_SCHEMA_VERSION:
            issues.append(
                f"meta.schema_version: expected {SUPPORTED_SCHEMA_VERSION}, got {meta.get('schema_version')!r}"
            )
        if not meta.get("content_version"):
            issues.append("meta.content_version is missing")

        is_sample = meta.get("sample") == "true"
        tables = {
            row[0]
            for row in conn.execute(
                "SELECT name FROM sqlite_master WHERE type = 'table'"
            )
        }
        if "question" not in tables or "question_option" not in tables:
            issues.append("question tables are missing (schema v1 database?)")
        issues.extend(_validate_methods(conn, tables))
        passages = conn.execute(
            "SELECT p.*, pa.year AS year FROM passage p "
            "JOIN paper pa ON pa.id = p.paper_id ORDER BY p.display_order"
        ).fetchall()
        if not passages:
            issues.append("no passages")
        for passage in passages:
            title = passage["title_zh"]
            if title is None or not title.strip() or title.strip() in {".", "。"}:
                issues.append(f"{passage['key']}: missing title_zh")
            elif "\n" in title or "\r" in title:
                issues.append(f"{passage['key']}: title_zh contains a newline")
            paragraphs = conn.execute(
                "SELECT * FROM paragraph WHERE passage_id = ? ORDER BY ordinal",
                (passage["id"],),
            ).fetchall()
            if not paragraphs:
                issues.append(f"{passage['key']}: no paragraphs")
            for expected, paragraph in enumerate(paragraphs, start=1):
                if paragraph["ordinal"] != expected:
                    issues.append(
                        f"{paragraph['key']}: ordinal {paragraph['ordinal']} != {expected}"
                    )
                sentences = conn.execute(
                    "SELECT * FROM sentence WHERE paragraph_id = ? ORDER BY ordinal",
                    (paragraph["id"],),
                ).fetchall()
                if not sentences:
                    issues.append(f"{paragraph['key']}: no sentences")
                for expected_sentence, sentence in enumerate(sentences, start=1):
                    if sentence["ordinal"] != expected_sentence:
                        issues.append(
                            f"{sentence['key']}: ordinal {sentence['ordinal']} != {expected_sentence}"
                        )
                    if sentence["exam_no"] is not None:
                        issues.append(
                            f"{sentence['key']}: exam_no is not supported by the skeleton"
                        )
                joined = " ".join(sentence["text_en"] for sentence in sentences)
                if _normalise(joined) != _normalise(paragraph["text_en"]):
                    issues.append(
                        f"{paragraph['key']}: text_en does not match sentence concatenation"
                    )
                if (
                    paragraph["translation_status"] == "missing"
                    and paragraph["text_zh"] is not None
                ):
                    issues.append(
                        f"{paragraph['key']}: missing translation has text_zh"
                    )
                if (
                    paragraph["translation_status"] in {"source", "machine"}
                    and not paragraph["text_zh"]
                ):
                    issues.append(
                        f"{paragraph['key']}: translated paragraph has no text_zh"
                    )
            if passage["part"] == "B" and passage["part_b_type"] is None:
                issues.append(f"{passage['key']}: Part B without part_b_type")
            if passage["part"] != "B" and passage["part_b_type"] is not None:
                issues.append(f"{passage['key']}: non-Part B with part_b_type")
            if passage["part"] == "A" and "question" in tables:
                issues.extend(
                    _validate_questions(
                        conn,
                        passage,
                        year=int(passage["year"]),
                        required=not is_sample,
                    )
                )
    finally:
        conn.close()
    return issues


__all__ = [
    "BuildResult",
    "build_content_db",
    "load_manifest",
    "validate_content_db",
]
