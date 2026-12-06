from __future__ import annotations

import sqlite3
from pathlib import Path

import pytest
import yaml

from readingbook_pipeline.build_sqlite import build_content_db, validate_content_db

FIXTURE = Path(__file__).parent / "fixtures" / "jingbian_text_sample.md"


def _manifest(tmp_path: Path, *, titles: dict | None = None) -> Path:
    manifest = {
        "schema": 1,
        "sample": True,
        "content_version": "2026-11-24.1",
        "generated_at": "2026-11-24T00:00:00Z",
        "papers": [
            {
                "year": 2024,
                "code": "english1",
                "title": "Test Paper",
                "parts": {
                    "A": {
                        "passages": [
                            {
                                "text_no": 1,
                                "source": "jingbian",
                                "source_path": str(FIXTURE),
                                "title_en": "A Test Article",
                            }
                        ]
                    }
                },
            }
        ],
    }
    if titles is not None:
        manifest["titles"] = "titles.yaml"
        (tmp_path / "titles.yaml").write_text(
            yaml.safe_dump(titles, allow_unicode=True), encoding="utf-8"
        )
    path = tmp_path / "manifest.yaml"
    path.write_text(yaml.safe_dump(manifest, allow_unicode=True), encoding="utf-8")
    return path


def _titles(title: str, source: str = "heading") -> dict:
    return {
        "schema": 1,
        "titles": {"2024-A-T1": {"title": title, "source": source}},
    }


def test_build_content_db_from_fixture(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    result = build_content_db(_manifest(tmp_path), out)

    assert result.passage_count == 1
    assert result.paragraph_count == 3
    assert result.sentence_count == 6
    assert result.issues == []
    assert out.exists()

    conn = sqlite3.connect(out)
    try:
        assert conn.execute("PRAGMA user_version").fetchone()[0] == 2
        meta = dict(conn.execute("SELECT key, value FROM meta"))
        assert meta["schema_version"] == "2"
        assert meta["content_version"] == "2026-11-24.1"
        assert meta["source_audit"]
        assert conn.execute("PRAGMA integrity_check").fetchone()[0] == "ok"

        passage = conn.execute("SELECT * FROM passage").fetchone()
        assert passage is not None
        assert passage[1] == "2024-A-T1"
        assert passage[8] == 80

        paragraphs = conn.execute(
            "SELECT key, text_en, text_zh, translation_status FROM paragraph ORDER BY ordinal"
        ).fetchall()
        assert len(paragraphs) == 3
        assert paragraphs[0][3] == "source"
        assert paragraphs[0][2] is not None

        sentences = conn.execute("SELECT COUNT(*) FROM sentence").fetchone()[0]
        assert sentences == 6
    finally:
        conn.close()


def test_validate_reports_no_issues(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    build_content_db(_manifest(tmp_path), out)

    assert validate_content_db(out) == []


def test_build_applies_title_registry(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    result = build_content_db(_manifest(tmp_path, titles=_titles("注册表标题")), out)

    assert result.issues == []
    conn = sqlite3.connect(out)
    try:
        title = conn.execute("SELECT title_zh FROM passage").fetchone()[0]
    finally:
        conn.close()
    assert title == "注册表标题"


def test_registry_must_cover_manifest(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="missing keys"):
        build_content_db(
            _manifest(tmp_path, titles={"schema": 1, "titles": {}}),
            tmp_path / "content.sqlite",
        )


def test_registry_rejects_placeholder(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="placeholder"):
        build_content_db(
            _manifest(tmp_path, titles=_titles(".")),
            tmp_path / "content.sqlite",
        )


def test_validate_reports_missing_title(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    build_content_db(_manifest(tmp_path), out)
    conn = sqlite3.connect(out)
    try:
        conn.execute("UPDATE passage SET title_zh = NULL")
        conn.commit()
    finally:
        conn.close()

    assert any("missing title_zh" in issue for issue in validate_content_db(out))


def test_build_warns_on_long_title(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    result = build_content_db(_manifest(tmp_path, titles=_titles("长" * 29)), out)

    assert any("title_zh has 29 characters" in issue for issue in result.issues)
    assert validate_content_db(out) == []


def test_real_title_registry_covers_manifest() -> None:
    config = Path(__file__).parents[1] / "config"
    manifest = yaml.safe_load((config / "manifest.yaml").read_text(encoding="utf-8"))
    registry = yaml.safe_load(
        (config / "passage-titles.yaml").read_text(encoding="utf-8")
    )
    expected = {
        f"{paper['year']}-A-T{text_no}"
        for paper in manifest["papers"]
        for text_no in paper["parts"]["A"]["texts"]
    }
    assert manifest["titles"] == "passage-titles.yaml"
    assert set(registry["titles"]) == expected
    assert all(
        entry["title"].strip() and entry["title"].strip() not in {".", "。"}
        for entry in registry["titles"].values()
    )
