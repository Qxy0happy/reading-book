from __future__ import annotations

import sqlite3
from pathlib import Path

import pytest
import yaml

from readingbook_pipeline.build_sqlite import (
    REPO_ROOT,
    build_content_db,
    load_manifest,
    validate_content_db,
)
from readingbook_pipeline.sources.questions import (
    build_question_drafts,
    load_part_a_questions,
    parse_part_a_answers,
    parse_part_a_questions,
    parse_zhutijiexi_explanations,
)

FIXTURES = Path(__file__).parent / "fixtures"
QUESTION_PAPER = FIXTURES / "question_paper.md"
QUESTION_EXPLANATIONS = FIXTURES / "question_explanations.md"
JINGBIAN = FIXTURES / "jingbian_text_sample.md"


def _write(tmp_path: Path, name: str, body: str) -> Path:
    path = tmp_path / name
    path.write_text(body, encoding="utf-8")
    return path


def _manifest(tmp_path: Path) -> Path:
    manifest: dict = {
        "schema": 1,
        "content_version": "2026-12-06.1",
        "generated_at": "2026-12-06T00:00:00Z",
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
                                "source_path": str(JINGBIAN),
                            }
                        ]
                    }
                },
                "questions": {
                    "source_path": str(QUESTION_PAPER),
                    "explanations": [
                        {"path": str(QUESTION_EXPLANATIONS), "source": "zhutijiexi"}
                    ],
                },
            }
        ],
    }
    path = tmp_path / "manifest.yaml"
    path.write_text(yaml.safe_dump(manifest, allow_unicode=True), encoding="utf-8")
    return path


# ---------------------------------------------------------------------------
# Answer-table formats
# ---------------------------------------------------------------------------


def test_answers_read_only_part_a_rows_from_2004(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "| 21 ~ 25 CDADA | 26 ~ 30 BCDAB |\n| 41 ~ 45 CADBC | 46 ~ 50 ADCBD |\n",
    )
    answers = parse_part_a_answers(source, 2004)
    assert answers[41] == "C"
    assert answers[50] == "D"
    assert 21 not in answers


def test_answers_split_table_cells_2020(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "| 16 ~ 20 | BABCD | 21 ~ 25 | CBDBC | 26 ~ 30 | DACAD |\n",
    )
    answers = parse_part_a_answers(source, 2020)
    assert [answers[number] for number in range(21, 31)] == list("CBDBCDACAD")


def test_answers_plain_text_escaped_tilde_2021(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "1 \\~ 5 CDABA 6 \\~ 10 ACBAC 21 \\~ 25 CABDD\n"
        "26 \\~ 30 BDCCA 31 \\~ 35 DACDA 36 \\~ 40 BAACD\n",
    )
    answers = parse_part_a_answers(source, 2021)
    assert len(answers) == 20
    assert answers[21] == "C"
    assert answers[40] == "D"


def test_answers_one_range_per_line_2022(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "21 \\~ 25 ACDDB\n\n26 \\~ 30 CBCDA\n",
    )
    answers = parse_part_a_answers(source, 2022)
    assert answers[21] == "A"
    assert answers[30] == "A"


def test_answers_inline_text_rows_2024(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "Text 1 21. D 22. D 23. A 24. B 25. A\nText 2 26. A 27. B 28. D 29. C 30. B\n",
    )
    answers = parse_part_a_answers(source, 2024, layout="paper")
    assert [answers[number] for number in range(21, 31)] == list("DDABAABDCB")


def test_answers_html_table_2025(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "<table><tr><td>21. C</td><td>22. A</td><td>23. A</td>"
        "<td>24. B</td><td>25. A</td></tr></table>",
    )
    answers = parse_part_a_answers(source, 2025, layout="paper")
    assert [answers[number] for number in range(21, 26)] == list("CAABA")


def test_conflicting_answers_are_rejected(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "answers.md",
        "Text 1 21. D 22. D 23. A 24. B 25. A\n<td>21. C</td>\n",
    )
    with pytest.raises(ValueError, match="conflicting answer keys"):
        parse_part_a_answers(source, 2024)


# ---------------------------------------------------------------------------
# Question blocks
# ---------------------------------------------------------------------------


def test_question_blocks_cover_all_formats() -> None:
    questions = parse_part_a_questions(QUESTION_PAPER, 2024)
    assert len(questions) == 20
    assert questions[22].stem_en == "The second question has no dot"
    assert questions[24].stem_en.startswith("Fourth question in a table")
    assert len(questions[24].options) == 4
    assert 41 not in questions
    assert all("Part B" not in question.stem_en for question in questions.values())


def test_double_period_stem_is_parsed(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "paper.md",
        "## Part A\n\n## Text 2\n\n"
        "28..According to Paragraph 4, Entergy seems to have problems.\n\n"
        "A. one\nB. two\nC. three\nD. four\n",
    )
    questions = parse_part_a_questions(source, 2012)
    assert questions[28].stem_en.startswith("According to Paragraph 4")


def test_table_wrapped_stem_is_parsed(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "paper.md",
        "## Part A\n\n## Text 2\n\n"
        "| 27. According to Bruce Alberts, science can serve as ___. |\n"
        "| --- |\n\nA. a protector\nB. a judge\nC. a critic\nD. a guide\n",
    )
    questions = parse_part_a_questions(source, 2005)
    assert (
        questions[27].stem_en == "According to Bruce Alberts, science can serve as ___."
    )


def test_bare_number_stem_is_parsed(tmp_path: Path) -> None:
    source = _write(
        tmp_path,
        "paper.md",
        "## Part A\n\n## Text 1\n\n21\n\nWhich role is required?\n\n"
        "A. one\nB. two\nC. three\nD. four\n",
    )
    questions = parse_part_a_questions(source, 2025)
    assert questions[21].stem_en == "Which role is required?"


def test_build_question_drafts_is_all_or_nothing() -> None:
    questions = load_part_a_questions(2024, QUESTION_PAPER)
    del questions[23]
    drafts, problems = build_question_drafts(2024, 1, questions)
    assert drafts == []
    assert problems == ["2024 q23: missing"]


# ---------------------------------------------------------------------------
# Explanations
# ---------------------------------------------------------------------------


def test_explanations_strip_duplicated_material() -> None:
    explanations = parse_zhutijiexi_explanations(QUESTION_EXPLANATIONS, 2024)
    assert sorted(explanations) == [21, 22, 23, 24, 25]
    body = explanations[25]
    assert body.startswith("【路径一】")
    assert "【干扰排除】" in body
    assert "选项出处" not in body
    assert "Option A" not in body
    assert "![page]" not in body
    assert "公众号" not in body
    assert "Part B" not in body


# ---------------------------------------------------------------------------
# Build integration
# ---------------------------------------------------------------------------


def test_build_inserts_questions(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    result = build_content_db(_manifest(tmp_path), out)

    assert result.question_count == 5
    assert result.question_option_count == 20
    assert result.issues == []
    assert validate_content_db(out) == []

    conn = sqlite3.connect(out)
    try:
        assert conn.execute("PRAGMA user_version").fetchone()[0] == 2
        meta = dict(conn.execute("SELECT key, value FROM meta"))
        assert meta["schema_version"] == "2"
        rows = conn.execute(
            "SELECT number, stem_en, answer_key, explanation_source, explanation "
            "FROM question ORDER BY number"
        ).fetchall()
        assert [row[0] for row in rows] == [21, 22, 23, 24, 25]
        assert rows[0][2] == "C"
        assert rows[0][3] == "zhutijiexi"
        assert rows[0][4].startswith("【路径一】")
        options = conn.execute(
            "SELECT option_key, ordinal FROM question_option "
            "WHERE question_id = (SELECT id FROM question WHERE number = 24) "
            "ORDER BY ordinal"
        ).fetchall()
        assert options == [("A", 1), ("B", 2), ("C", 3), ("D", 4)]
    finally:
        conn.close()


def test_validate_requires_questions_for_real_build(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    build_content_db(_manifest(tmp_path), out)
    conn = sqlite3.connect(out)
    try:
        conn.execute("DELETE FROM question")
        conn.commit()
    finally:
        conn.close()

    issues = validate_content_db(out)
    assert any("no questions" in issue for issue in issues)


def test_validate_rejects_wrong_question_numbers(tmp_path: Path) -> None:
    out = tmp_path / "content.sqlite"
    build_content_db(_manifest(tmp_path), out)
    conn = sqlite3.connect(out)
    try:
        conn.execute("UPDATE question SET number = 30 WHERE number = 25")
        conn.commit()
    finally:
        conn.close()

    issues = validate_content_db(out)
    assert any("question numbers" in issue for issue in issues)


def test_partial_questions_are_rejected(tmp_path: Path) -> None:
    broken = _write(
        tmp_path,
        "broken.md",
        QUESTION_PAPER.read_text(encoding="utf-8").replace("25. Fifth question?\n", ""),
    )
    manifest = _manifest(tmp_path)
    data = yaml.safe_load(manifest.read_text(encoding="utf-8"))
    data["papers"][0]["questions"]["source_path"] = str(broken)
    manifest.write_text(yaml.safe_dump(data, allow_unicode=True), encoding="utf-8")

    with pytest.raises(ValueError, match="incomplete"):
        load_manifest(manifest)


def test_missing_questions_config_is_rejected(tmp_path: Path) -> None:
    manifest = _manifest(tmp_path)
    data = yaml.safe_load(manifest.read_text(encoding="utf-8"))
    del data["papers"][0]["questions"]
    manifest.write_text(yaml.safe_dump(data, allow_unicode=True), encoding="utf-8")

    with pytest.raises(ValueError, match="no questions config"):
        load_manifest(manifest)


# ---------------------------------------------------------------------------
# Real corpus
# ---------------------------------------------------------------------------


def test_real_manifest_covers_every_part_a_passage() -> None:
    config = Path(__file__).parents[1] / "config"
    manifest = yaml.safe_load((config / "manifest.yaml").read_text(encoding="utf-8"))
    first_source = Path(manifest["papers"][0]["questions"]["source_path"])
    if not (REPO_ROOT / first_source).exists():
        pytest.skip("real question sources are not available")

    _, papers = load_manifest(config / "manifest.yaml")
    passages = [passage for paper in papers for passage in paper.passages]
    assert len(passages) == 88
    for passage in passages:
        assert len(passage.questions) == 5, passage.key
        for question in passage.questions:
            assert question.answer_key in {"A", "B", "C", "D"}
            assert [option.option_key for option in question.options] == list("ABCD")
            assert question.explanation, question.number
            assert question.explanation_source == "zhutijiexi"

    answers = {
        (paper.year, question.number): question.answer_key
        for paper in papers
        for passage in paper.passages
        for question in passage.questions
    }
    assert answers[(2004, 41)] == "C"
    assert answers[(2023, 33)] == "A"
    assert answers[(2025, 40)] == "D"
    assert len({number for year, number in answers if year == 2004}) == 20
