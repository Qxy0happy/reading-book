"""Parse in-app method modules from the wangwushu skills and config."""

from __future__ import annotations

import json
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import yaml

REPO_ROOT = Path(__file__).resolve().parents[3]
DEFAULT_METHODS_CONFIG = Path(__file__).resolve().parents[2] / "config" / "methods.yaml"
DEFAULT_SKILLS_ROOT = REPO_ROOT / ".agents" / "skills"

SUPPORT_DOCS = (
    ("cheatsheet", "cheatsheet.md", "速查"),
    ("glossary", "glossary.md", "术语"),
    ("patterns", "patterns.md", "技法"),
)

BANNED_MARKDOWN_MARKERS = (
    "<!--",
    "argument-hint",
    "/tmp/wangwushu",
    "Full text:",
    "如何使用本技能",
    "主题索引",
    "支持文件",
    "章节索引",
)


@dataclass(frozen=True)
class WizardOptionDraft:
    ordinal: int
    label: str
    result_title: str
    result_body: str


@dataclass(frozen=True)
class DecisionWizardDraft:
    prompt: str
    options: list[WizardOptionDraft]


@dataclass(frozen=True)
class MethodDocumentDraft:
    kind: str
    key: str
    title: str
    summary: str
    ordinal: int
    markdown: str


@dataclass(frozen=True)
class MethodModuleDraft:
    key: str
    title: str
    subtitle: str
    tagline: str
    author: str
    source_note: str
    source_list: str
    scope_note: str
    display_order: int
    documents: list[MethodDocumentDraft] = field(default_factory=list)
    wizard: DecisionWizardDraft | None = None

    def document(self, kind: str) -> MethodDocumentDraft:
        for document in self.documents:
            if document.kind == kind:
                return document
        raise KeyError(f"{self.key}: missing {kind} document")


def _split_sections(markdown: str) -> dict[str, str]:
    sections: dict[str, list[str]] = {}
    current: str | None = None
    for line in markdown.splitlines():
        if line.startswith("## "):
            current = line[3:].strip()
            sections[current] = []
            continue
        if current is not None:
            sections[current].append(line)
    return {key: "\n".join(lines).strip() for key, lines in sections.items()}


def _first_heading(markdown: str) -> str:
    for line in markdown.splitlines():
        if line.startswith("# "):
            return line[2:].strip()
    return ""


def _strip_heading(markdown: str, *, required: bool = True) -> tuple[str, str]:
    lines = markdown.splitlines()
    for index, line in enumerate(lines):
        if line.startswith("# "):
            title = line[2:].strip()
            remaining = lines[:index] + lines[index + 1 :]
            return title, "\n".join(remaining).strip()
    if required:
        raise ValueError("markdown document is missing an H1 heading")
    return "", markdown.strip()


def _clean_markdown(markdown: str) -> str:
    text = re.sub(r"<!--.*?-->", "", markdown, flags=re.DOTALL)
    return text.strip()


def _validate_markdown(markdown: str, *, label: str) -> None:
    for marker in BANNED_MARKDOWN_MARKERS:
        if marker in markdown:
            raise ValueError(f"{label}: contains agent scaffolding marker {marker!r}")


def _metadata(markdown: str) -> tuple[str, str, str]:
    author = ""
    source = ""
    generated = ""
    author_match = re.search(r"\*\*作者\*\*：([^|\n]+)", markdown)
    if author_match:
        author = author_match.group(1).strip()
    source_match = re.search(r"\*\*来源\*\*：([^|\n]+)", markdown)
    if source_match:
        source = source_match.group(1).strip()
    generated_match = re.search(r"\*\*生成\*\*：([^|\n]+)", markdown)
    if generated_match:
        generated = generated_match.group(1).strip()
    return author, source, generated


def _load_provenance(skill_dir: Path) -> tuple[list[str], str]:
    path = skill_dir / "provenance.json"
    if not path.exists():
        return [], ""
    data = json.loads(path.read_text(encoding="utf-8"))
    sources = []
    for item in data.get("sources", []) or []:
        if isinstance(item, dict):
            filename = item.get("filename")
            if isinstance(filename, str) and filename.strip():
                sources.append(filename.strip())
    generated = data.get("generated_on")
    generated_text = str(generated) if generated else ""
    return sources, generated_text


def _chapter_index(sections: dict[str, str]) -> dict[str, tuple[str, str]]:
    section = sections.get("章节索引", "")
    index: dict[str, tuple[str, str]] = {}
    for line in section.splitlines():
        if "chapters/" not in line:
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) < 3:
            continue
        match = re.search(r"\(chapters/([^)]+)\)", cells[0])
        if not match:
            continue
        index[Path(match.group(1)).name] = (cells[1], cells[2])
    return index


_CHAPTER_PREFIX = re.compile(r"^(?:Chapter\s+\d+\s*[:：]\s*|第\s*\d+\s*章\s*[:：]\s*)")


def _clean_chapter_title(title: str) -> str:
    return _CHAPTER_PREFIX.sub("", title).strip()


def _load_skill_documents(
    module_key: str, skill_dir: Path
) -> tuple[list[MethodDocumentDraft], str, str]:
    skill_path = skill_dir / "SKILL.md"
    if not skill_path.exists():
        raise FileNotFoundError(f"{module_key}: missing {skill_path}")
    raw_skill = skill_path.read_text(encoding="utf-8")
    cleaned_skill = _clean_markdown(raw_skill)
    sections = _split_sections(cleaned_skill)

    core = sections.get("核心框架与心智模型")
    if not core:
        raise ValueError(f"{module_key}: missing 核心框架与心智模型 section")
    core = core.strip()
    _validate_markdown(core, label=f"{module_key}.core")

    scope = ""
    for heading, body in sections.items():
        if "范围" in heading and "限制" in heading:
            scope = body.strip()
            break
    if not scope:
        for heading, body in sections.items():
            if "scope" in heading.lower() and "limit" in heading.lower():
                scope = body.strip()
                break
    if not scope:
        scope = ""
    _validate_markdown(scope, label=f"{module_key}.scope")

    documents: list[MethodDocumentDraft] = [
        MethodDocumentDraft(
            kind="core",
            key="core",
            title="核心框架",
            summary="",
            ordinal=0,
            markdown=core,
        )
    ]

    chapter_dir = skill_dir / "chapters"
    chapter_files = sorted(chapter_dir.glob("*.md")) if chapter_dir.exists() else []
    if not chapter_files:
        raise ValueError(f"{module_key}: no chapter documents")
    index = _chapter_index(sections)
    for ordinal, chapter_path in enumerate(chapter_files, start=1):
        raw_chapter = chapter_path.read_text(encoding="utf-8")
        heading, body = _strip_heading(_clean_markdown(raw_chapter))
        index_title, summary = index.get(chapter_path.name, ("", ""))
        title = (
            index_title.strip() or _clean_chapter_title(heading) or chapter_path.stem
        )
        body = body.strip()
        _validate_markdown(body, label=f"{module_key}.{chapter_path.name}")
        key = chapter_path.name.split("-", 1)[0]
        documents.append(
            MethodDocumentDraft(
                kind="chapter",
                key=key,
                title=title,
                summary=summary.strip(),
                ordinal=ordinal,
                markdown=body,
            )
        )

    for ordinal, (kind, filename, title) in enumerate(SUPPORT_DOCS, start=1):
        support_path = skill_dir / filename
        if not support_path.exists():
            raise FileNotFoundError(f"{module_key}: missing {support_path}")
        _, body = _strip_heading(
            _clean_markdown(support_path.read_text(encoding="utf-8"))
        )
        body = body.strip()
        _validate_markdown(body, label=f"{module_key}.{filename}")
        documents.append(
            MethodDocumentDraft(
                kind=kind,
                key=kind,
                title=title,
                summary="",
                ordinal=ordinal,
                markdown=body,
            )
        )

    return documents, scope, cleaned_skill


def _parse_wizard(module_key: str, raw: Any) -> DecisionWizardDraft:
    if not isinstance(raw, dict):
        raise TypeError(f"{module_key}.wizard must be a mapping")
    prompt = str(raw.get("prompt") or "").strip()
    if not prompt:
        raise ValueError(f"{module_key}.wizard.prompt must be non-empty")
    options_raw = raw.get("options")
    if not isinstance(options_raw, list) or len(options_raw) < 2:
        raise ValueError(f"{module_key}.wizard.options must have at least 2 entries")
    options: list[WizardOptionDraft] = []
    for ordinal, item in enumerate(options_raw, start=1):
        if not isinstance(item, dict):
            raise TypeError(f"{module_key}.wizard option {ordinal} must be a mapping")
        label = str(item.get("label") or "").strip()
        title = str(item.get("title") or "").strip()
        body = _clean_markdown(str(item.get("body") or ""))
        if not label or not title or not body:
            raise ValueError(
                f"{module_key}.wizard option {ordinal} needs label, title and body"
            )
        _validate_markdown(body, label=f"{module_key}.wizard option {ordinal}")
        options.append(
            WizardOptionDraft(
                ordinal=ordinal,
                label=label,
                result_title=title,
                result_body=body,
            )
        )
    return DecisionWizardDraft(prompt=prompt, options=options)


def load_methods(
    config_path: str | Path | None = None,
    skills_root: str | Path | None = None,
) -> list[MethodModuleDraft]:
    config_file = Path(config_path) if config_path else DEFAULT_METHODS_CONFIG
    root = Path(skills_root) if skills_root else DEFAULT_SKILLS_ROOT
    data = yaml.safe_load(config_file.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise TypeError(f"methods config {config_file} must be a mapping")
    if data.get("schema") != 1:
        raise ValueError(
            f"methods config {config_file}: unsupported schema {data.get('schema')!r}"
        )
    raw_modules = data.get("modules")
    if not isinstance(raw_modules, list) or not raw_modules:
        raise ValueError(
            f"methods config {config_file}: modules must be a non-empty list"
        )

    modules: list[MethodModuleDraft] = []
    seen_keys: set[str] = set()
    for order, entry in enumerate(raw_modules, start=1):
        if not isinstance(entry, dict):
            raise TypeError(f"methods module {order} must be a mapping")
        key = str(entry.get("key") or "").strip()
        skill = str(entry.get("skill") or "").strip()
        title = str(entry.get("title") or "").strip()
        tagline = str(entry.get("tagline") or "").strip()
        if not key or not skill or not title or not tagline:
            raise ValueError(
                f"methods module {order} needs key, skill, title and tagline"
            )
        if key in seen_keys:
            raise ValueError(f"methods config: duplicate module key {key!r}")
        seen_keys.add(key)
        skill_dir = root / skill
        if not skill_dir.is_dir():
            raise FileNotFoundError(f"{key}: skill directory not found: {skill_dir}")
        raw_skill = (skill_dir / "SKILL.md").read_text(encoding="utf-8")
        subtitle = _first_heading(_clean_markdown(raw_skill))
        author, source, _generated = _metadata(raw_skill)
        if not author:
            raise ValueError(f"{key}: missing author metadata")
        sources, generated_on = _load_provenance(skill_dir)
        if source:
            source_note = f"来源：{source}"
        elif sources:
            source_note = f"来源：王无术视频转写（{len(sources)} 个）"
        else:
            source_note = "来源：王无术视频转写"
        source_lines = [f"- {item}" for item in sources]
        if generated_on:
            source_lines.append(f"- 整理日期：{generated_on}")
        source_list = "\n".join(source_lines)
        documents, scope, _ = _load_skill_documents(key, skill_dir)
        wizard = _parse_wizard(key, entry.get("wizard"))
        modules.append(
            MethodModuleDraft(
                key=key,
                title=title,
                subtitle=subtitle,
                tagline=tagline,
                author=author,
                source_note=source_note,
                source_list=source_list,
                scope_note=scope,
                display_order=order,
                documents=documents,
                wizard=wizard,
            )
        )
    return modules


def method_source_files(
    config_path: str | Path | None = None,
    skills_root: str | Path | None = None,
) -> list[Path]:
    config_file = Path(config_path) if config_path else DEFAULT_METHODS_CONFIG
    root = Path(skills_root) if skills_root else DEFAULT_SKILLS_ROOT
    data = yaml.safe_load(config_file.read_text(encoding="utf-8"))
    files = [config_file]
    for entry in data.get("modules", []) or []:
        skill = str(entry.get("skill") or "").strip()
        if not skill:
            continue
        skill_dir = root / skill
        if skill_dir.is_dir():
            files.extend(
                sorted(path for path in skill_dir.rglob("*") if path.is_file())
            )
    return files
