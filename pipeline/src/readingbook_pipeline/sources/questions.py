"""Part A question, answer-key and explanation adapters.

Two source layouts are supported:

``paper``
    A clean paper transcript (the ``真题及答案速查`` files): ``Text 1`` ...
    ``Text 4`` with ``NN. stem`` lines and ``A. option`` lines, plus an answer
    table near the end of the file.

``huangpishu``
    The jingbian volume: each year repeats the paper (``试题``) and the
    commentary (``试题精解``).  Questions come from the first ``试题`` run and
    answers from either an inline ``Text 1 21. D ...`` list or a standalone
    answer table.

Explanations come from the ``逐题细解`` volumes (``zhutijiexi``) or, as a
fallback, from the ``正误判断`` tables of the jingbian commentary.
"""

from __future__ import annotations

import html
import re
from dataclasses import dataclass, field
from pathlib import Path

from ..model import QuestionDraft, QuestionOptionDraft

CJK_RE = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff]")
_IMAGE_RE = re.compile(r"^!\[.*\]\(.*\)\s*$")
_PAGE_NO_RE = re.compile(r"^(?:page\s*)?\d{1,4}$", re.IGNORECASE)
_NOISE_RE = re.compile(r"公众号|旗胜考研|扫码|关注我们|微信号|QQ\s*群")
_HTML_TAG_RE = re.compile(
    r"</?(?:table|tr|td|th|thead|tbody|span|div|p|b|strong|br|font)\b[^>]*>",
    re.IGNORECASE,
)
_TABLE_SEPARATOR_RE = re.compile(r"^\|?[\s:|-]+\|$")

_PART_A_2004_START = 41
_PART_A_DEFAULT_START = 21
_QUESTIONS_PER_TEXT = 5
_OPTION_KEYS = ("A", "B", "C", "D")
_TEXT_COUNT = 4

# A heading that ends a question block.
_BOUNDARY_RE = re.compile(
    r"^(?:#{1,6}\s*)?(?:Text\s+\d+|Part\s+[A-C]\b|Section\b|(?:19|20)\d{2}\s*年|"
    r"答案速查|参考答案|答案汇总|答案速查表|七选五|第二节|"
    r"命题分析|英汉对照|篇章结构|答案解析|逐题细解|全文脉络|今年的)",
    re.IGNORECASE,
)
# First line of a question block, in any of the observed layouts.
_PLAIN_BLOCK_RE = re.compile(
    r"^(?:#{1,6}\s*)?(?:\|\s*)?(?P<num>\d{2})(?!\d)\s*[.．、:：]{0,2}\s*(?P<rest>.*?)\s*\|?\s*$"
)
_TABLE_BLOCK_RE = re.compile(
    r"^<table>\s*<tr>\s*<td[^>]*>\s*(?P<num>\d{2})\s*</td>\s*<td[^>]*>(?P<rest>.*?)</td>",
    re.IGNORECASE,
)
_OPTION_LINE_RE = re.compile(
    r"^(?:#{1,6}\s*)?(?:\|\s*)?(?:\[(?P<bracket>[A-D])\]|(?P<plain>[A-D])[.．、)）])\s*(?P<text>.*?)\s*\|?\s*$"
)
# First line of the analysis part of a block.
_BODY_START_RE = re.compile(
    r"^(?:#{1,6}\s*)?(?:【)?(?:找关键词|浏览后发现|梳理结构|从题干|从选项|答案精解|"
    r"第[一二三四1-9]步|定位|本题考查|题目要求|答案解析|本题|该题|此题)"
)
_LABEL_RE = re.compile(
    r"^(?:#{1,6}\s*)?(?:【)?(?:路径[一二]|干扰排除|考点剖析|错项剖析|答案精解)"
)
_ANCHOR_RE = re.compile(
    r"^(?:#{1,6}\s*)?(?:【)?(?:路径[一二]|从题干的角度解答|从选项的角度解答|"
    r"答案精解|答案解析|干扰排除|考点剖析|解题思路|试题精解|正确答案|【答案】|"
    r"浏览后发现|梳理结构)"
)

_RANGE_ANSWER_RE = re.compile(
    r"(?P<start>\d{1,2})\s*(?:\\\s*)?[~～—–-]\s*(?P<end>\d{1,2})\s*\|?\s*"
    r"(?P<letters>[A-D]{5})(?![A-Za-z])"
)
_INLINE_ANSWER_RE = re.compile(
    r"(?<![\d.])(?P<num>\d{2})\s*[.．]\s*(?P<letter>[A-D])(?![\w])"
)
_HTML_ANSWER_RE = re.compile(
    r"<td>\s*(?P<num>\d{2})\s*[.．、]\s*(?P<letter>[A-D])\s*</td>", re.IGNORECASE
)
_INLINE_ANSWER_LINE_RE = re.compile(r"^Text\s+\d", re.IGNORECASE)

_TABLE_ROW_RE = re.compile(r"<tr>(?P<body>.*?)</tr>", re.IGNORECASE | re.DOTALL)
_TABLE_CELL_RE = re.compile(r"<td[^>]*>(?P<cell>.*?)</td>", re.IGNORECASE | re.DOTALL)
_JUDGEMENT_MARK = re.compile(r"正误判断")

_HUANGPISHU_YEAR_RE = re.compile(r"^#\s*(?P<year>(?:19|20)\d{2})\s*年")
_PART_HEADING_RE = re.compile(r"^(?:#{1,6}\s*)Part\s+(?P<part>[A-C])\b", re.IGNORECASE)


@dataclass
class ParsedQuestion:
    number: int
    stem_en: str
    options: dict[str, str] = field(default_factory=dict)
    answer_key: str | None = None
    explanation: str | None = None
    explanation_source: str | None = None


# ---------------------------------------------------------------------------
# Question numbering
# ---------------------------------------------------------------------------


def part_a_ranges(year: int) -> list[tuple[int, int]]:
    """Return the four Part A question-number ranges for a paper."""
    start = _PART_A_2004_START if year <= 2004 else _PART_A_DEFAULT_START
    return [
        (start + _QUESTIONS_PER_TEXT * index, start + _QUESTIONS_PER_TEXT * index + 4)
        for index in range(_TEXT_COUNT)
    ]


def part_a_numbers(year: int) -> set[int]:
    return {
        number for low, high in part_a_ranges(year) for number in range(low, high + 1)
    }


def range_for_text(year: int, text_no: int) -> tuple[int, int]:
    ranges = part_a_ranges(year)
    if not 1 <= text_no <= len(ranges):
        raise ValueError(f"Part A has no Text {text_no}")
    return ranges[text_no - 1]


# ---------------------------------------------------------------------------
# Generic helpers
# ---------------------------------------------------------------------------


def _read_lines(path: str | Path) -> list[str]:
    return Path(path).read_text(encoding="utf-8").splitlines()


def _is_english_fragment(text: str) -> bool:
    stripped = text.strip()
    if len(stripped) < 8:
        return False
    if CJK_RE.search(stripped):
        return False
    if not re.search(r"[A-Za-z]{2}", stripped):
        return False
    return bool(re.match(r"^[A-Za-z\"'“”‘’(_]", stripped))


def _strip_tags(text: str) -> str:
    return html.unescape(_HTML_TAG_RE.sub("", text)).strip()


def _block_start(line: str) -> tuple[int, str] | None:
    """Return ``(number, inline_text)`` when ``line`` opens a question block."""
    stripped = line.strip()
    table_match = _TABLE_BLOCK_RE.match(stripped)
    if table_match:
        return int(table_match.group("num")), _strip_tags(table_match.group("rest"))
    plain_match = _PLAIN_BLOCK_RE.match(stripped)
    if plain_match:
        return int(plain_match.group("num")), plain_match.group("rest").strip()
    return None


def _first_stem_line(lines: list[str], start: int) -> tuple[str, int] | None:
    """Resolve the stem of a block, skipping blanks after a bare number line."""
    inline = _block_start(lines[start])
    if inline is not None and _is_english_fragment(inline[1]):
        return inline[1], start
    for index in range(start + 1, min(start + 4, len(lines))):
        candidate = lines[index].strip()
        if not candidate:
            continue
        if _is_english_fragment(candidate):
            return candidate, index
        return None
    return None


def _other_part_numbers(year: int) -> set[int]:
    """Question numbers that belong to Part B/C and end a Part A block."""
    if year <= 2004:
        return set(range(61, 66))
    return set(range(41, 51))


def _iter_blocks(lines: list[str], year: int) -> list[tuple[int, int, list[str]]]:
    """Return ``(number, stem_line_index, block_lines)`` for candidate blocks."""
    numbers = part_a_numbers(year)
    other_numbers = _other_part_numbers(year)
    starts: list[tuple[int, int]] = []
    boundaries: list[int] = []
    for index, line in enumerate(lines):
        stripped = line.strip()
        if not stripped:
            continue
        if _BOUNDARY_RE.match(stripped):
            boundaries.append(index)
            continue
        start = _block_start(stripped)
        if start is None:
            continue
        if start[0] in numbers:
            starts.append((index, start[0]))
        elif start[0] in other_numbers:
            boundaries.append(index)

    blocks: list[tuple[int, int, list[str]]] = []
    for position, (index, number) in enumerate(starts):
        end = len(lines)
        if position + 1 < len(starts):
            end = starts[position + 1][0]
        for boundary in boundaries:
            if index < boundary < end:
                end = boundary
                break
        blocks.append((number, index, lines[index:end]))
    return blocks


def _extract_options(block: list[str], stem_index: int = 0) -> dict[str, str]:
    """Collect the first English line for each option key A-D."""
    options: dict[str, str] = {}
    for index, line in enumerate(block):
        if index <= stem_index:
            continue
        match = _OPTION_LINE_RE.match(line.strip())
        if not match:
            continue
        key = match.group("bracket") or match.group("plain")
        text = match.group("text").strip()
        if key in options or key is None:
            continue
        if not text or CJK_RE.search(text) or not re.search(r"[A-Za-z]", text):
            continue
        options[key] = re.sub(r"\s+", " ", text).strip()
        if len(options) == len(_OPTION_KEYS):
            break
    return options


# ---------------------------------------------------------------------------
# Question parsing
# ---------------------------------------------------------------------------


def _huangpishu_sections(lines: list[str], year: int) -> dict[str, list[str]]:
    """Split the jingbian volume into the year's ``试题``/``答案``/``精解`` runs."""
    headings: list[tuple[int, int, str]] = []
    for index, line in enumerate(lines):
        match = _HUANGPISHU_YEAR_RE.match(line.strip())
        if not match:
            continue
        headings.append((index, int(match.group("year")), line))
    sections: dict[str, list[str]] = {kind: [] for kind in ("shiti", "daan", "jingjie")}
    for position, (index, heading_year, line) in enumerate(headings):
        if heading_year != year:
            continue
        end = headings[position + 1][0] if position + 1 < len(headings) else len(lines)
        if "试题精解" in line:
            kind = "jingjie"
        elif "参考答案" in line or "答案" in line:
            kind = "daan"
        else:
            kind = "shiti"
        if not sections[kind]:
            sections[kind] = lines[index:end]
    return sections


def _part_a_window(lines: list[str]) -> list[str]:
    """Restrict lines to the first ``Part A`` .. ``Part B`` run."""
    start = None
    for index, line in enumerate(lines):
        match = _PART_HEADING_RE.match(line.strip())
        if match and match.group("part") == "A":
            start = index + 1
            break
    if start is None:
        return lines
    for index in range(start, len(lines)):
        match = _PART_HEADING_RE.match(lines[index].strip())
        if match and match.group("part") in {"B", "C"}:
            return lines[start:index]
    return lines[start:]


def _parse_question_blocks(lines: list[str], year: int) -> dict[int, ParsedQuestion]:
    questions: dict[int, ParsedQuestion] = {}
    for number, start, block in _iter_blocks(lines, year):
        if number in questions:
            continue
        stem = _first_stem_line(lines, start)
        if stem is None:
            continue
        stem_text, stem_index = stem
        options = _extract_options(block, stem_index - start)
        if len(options) != len(_OPTION_KEYS):
            continue
        questions[number] = ParsedQuestion(
            number=number,
            stem_en=re.sub(r"\s+", " ", stem_text).strip(),
            options=options,
        )
    return questions


def parse_part_a_questions(
    source_path: str | Path, year: int, *, layout: str = "paper"
) -> dict[int, ParsedQuestion]:
    """Parse Part A stems and options from a paper or jingbian source."""
    lines = _read_lines(source_path)
    if layout == "huangpishu":
        sections = _huangpishu_sections(lines, year)
        if not sections["shiti"]:
            raise ValueError(f"{source_path}: no 试题 section for {year}")
        lines = _part_a_window(sections["shiti"])
    elif layout != "paper":
        raise ValueError(f"unsupported question layout {layout!r}")
    return _parse_question_blocks(lines, year)


# ---------------------------------------------------------------------------
# Answer keys
# ---------------------------------------------------------------------------


def _collect_answer_keys(lines: list[str], year: int) -> dict[int, str]:
    numbers = part_a_numbers(year)
    answers: dict[int, str] = {}

    def add(number: int, letter: str) -> str | None:
        if number not in numbers:
            return None
        previous = answers.get(number)
        if previous is not None and previous != letter:
            raise ValueError(
                f"conflicting answer keys for question {number}: "
                f"{previous!r} vs {letter!r}"
            )
        answers[number] = letter
        return None

    for line in lines:
        if _HTML_ANSWER_RE.search(line):
            for match in _HTML_ANSWER_RE.finditer(line):
                add(int(match.group("num")), match.group("letter"))
            continue
        if _INLINE_ANSWER_LINE_RE.match(line.strip()):
            for match in _INLINE_ANSWER_RE.finditer(line):
                add(int(match.group("num")), match.group("letter"))
            continue
        for match in _RANGE_ANSWER_RE.finditer(line):
            start = int(match.group("start"))
            end = int(match.group("end"))
            letters = match.group("letters")
            if end - start + 1 != len(letters):
                continue
            for offset, letter in enumerate(letters):
                add(start + offset, letter)
    return answers


def parse_part_a_answers(
    source_path: str | Path, year: int, *, layout: str = "paper"
) -> dict[int, str]:
    """Parse Part A answer letters from a paper or jingbian source."""
    lines = _read_lines(source_path)
    if layout == "paper":
        return _collect_answer_keys(lines, year)
    if layout != "huangpishu":
        raise ValueError(f"unsupported answer layout {layout!r}")
    sections = _huangpishu_sections(lines, year)
    for kind in ("shiti", "daan", "jingjie"):
        answers = _collect_answer_keys(sections[kind], year)
        if len(answers) == len(part_a_numbers(year)):
            return answers
    merged: dict[int, str] = {}
    for kind in ("shiti", "daan", "jingjie"):
        for number, letter in _collect_answer_keys(sections[kind], year).items():
            merged.setdefault(number, letter)
    return merged


# ---------------------------------------------------------------------------
# Explanations: 逐题细解
# ---------------------------------------------------------------------------


def _clean_explanation(raw_lines: list[str]) -> str:
    cleaned: list[str] = []
    for raw in raw_lines:
        line = raw.strip()
        if not line:
            if cleaned and cleaned[-1] != "":
                cleaned.append("")
            continue
        if _IMAGE_RE.match(line) or _PAGE_NO_RE.match(line):
            continue
        if _NOISE_RE.search(line):
            continue
        if _TABLE_SEPARATOR_RE.match(line):
            continue
        if line.startswith("|") and line.endswith("|"):
            cells = [cell.strip() for cell in line.strip("|").split("|")]
            line = " ".join(cell for cell in cells if cell)
        else:
            line = _strip_tags(line)
        line = re.sub(r"^#{1,6}\s*", "", line)
        line = " ".join(line.split())
        if line:
            cleaned.append(line)
    while cleaned and cleaned[-1] == "":
        cleaned.pop()
    return "\n".join(cleaned).strip()


def _trim_front(lines: list[str]) -> list[str]:
    """Drop translations and 选项出处 blocks that precede the analysis body."""
    labels: list[str] = []
    for index, raw in enumerate(lines):
        line = raw.strip()
        if not line:
            continue
        if _LABEL_RE.match(line):
            labels.append(line)
            continue
        if _BODY_START_RE.match(line):
            head: list[str] = []
            for label in labels:
                if label not in head:
                    head.append(label)
            return head + lines[index:]
    return lines


def _extract_explanation(block: list[str]) -> str | None:
    anchor = None
    for index, line in enumerate(block[1:], start=1):
        if _ANCHOR_RE.match(line.strip()):
            anchor = index
            break
    if anchor is None:
        return None
    text = _clean_explanation(_trim_front(block[anchor:]))
    return text or None


def parse_zhutijiexi_explanations(source_path: str | Path, year: int) -> dict[int, str]:
    """Parse per-question explanation bodies from a 逐题细解 volume."""
    lines = _read_lines(source_path)
    explanations: dict[int, str] = {}
    for number, start, block in _iter_blocks(lines, year):
        if number in explanations:
            continue
        if _first_stem_line(lines, start) is None:
            continue
        text = _extract_explanation(block)
        if text:
            explanations[number] = text
    return explanations


# ---------------------------------------------------------------------------
# Explanations: jingbian 正误判断 tables (fallback)
# ---------------------------------------------------------------------------


def _judgement_cells(line: str) -> list[tuple[str, str]]:
    pairs: list[tuple[str, str]] = []
    for row in _TABLE_ROW_RE.finditer(line):
        cells = [
            _strip_tags(cell.group("cell"))
            for cell in _TABLE_CELL_RE.finditer(row.group("body"))
        ]
        if cells and _JUDGEMENT_MARK.fullmatch(cells[0]):
            cells = cells[1:]
        if len(cells) % 2:
            continue
        for index in range(0, len(cells) - 1, 2):
            key = cells[index].strip()
            text = cells[index + 1].strip()
            if key in _OPTION_KEYS and text:
                pairs.append((key, text))
    return pairs


def parse_huangpishu_explanations(source_path: str | Path, year: int) -> dict[int, str]:
    """Extract ``正误判断`` option analyses from the jingbian commentary."""
    lines = _read_lines(source_path)
    sections = _huangpishu_sections(lines, year)
    numbers = sorted(part_a_numbers(year))
    tables: list[str] = []
    for line in sections["jingjie"]:
        if _JUDGEMENT_MARK.search(line):
            pairs = _judgement_cells(line)
            if pairs:
                tables.append("\n".join(f"{key}. {text}" for key, text in pairs))
    if not tables:
        return {}
    explanations: dict[int, str] = {}
    for number, table in zip(numbers, tables):
        explanations[number] = table
    return explanations


def parse_explanations(
    source_path: str | Path, year: int, *, source: str
) -> dict[int, str]:
    if source == "zhutijiexi":
        return parse_zhutijiexi_explanations(source_path, year)
    if source == "huangpishu":
        return parse_huangpishu_explanations(source_path, year)
    raise ValueError(f"unsupported explanation source {source!r}")


# ---------------------------------------------------------------------------
# Assembly
# ---------------------------------------------------------------------------


def load_part_a_questions(
    year: int,
    question_path: str | Path,
    *,
    layout: str = "paper",
    explanation_sources: list[tuple[str | Path, str]] | None = None,
) -> dict[int, ParsedQuestion]:
    """Load stems, options, answers and explanations for one paper."""
    questions = parse_part_a_questions(question_path, year, layout=layout)
    answers = parse_part_a_answers(question_path, year, layout=layout)
    for number, question in questions.items():
        question.answer_key = answers.get(number)

    for path, source in explanation_sources or []:
        if all(question.explanation for question in questions.values()):
            break
        try:
            parsed = parse_explanations(path, year, source=source)
        except OSError, ValueError:
            continue
        for number, question in questions.items():
            if question.explanation is None and number in parsed:
                question.explanation = parsed[number]
                question.explanation_source = source
    return questions


def build_question_drafts(
    year: int,
    text_no: int,
    questions: dict[int, ParsedQuestion],
) -> tuple[list[QuestionDraft], list[str]]:
    """Build the question rows for one Text, all-or-nothing."""
    low, high = range_for_text(year, text_no)
    numbers = list(range(low, high + 1))
    problems: list[str] = []
    drafts: list[QuestionDraft] = []
    for number in numbers:
        question = questions.get(number)
        if question is None:
            problems.append(f"{year} q{number}: missing")
            continue
        if not question.stem_en.strip():
            problems.append(f"{year} q{number}: empty stem")
            continue
        if question.answer_key not in _OPTION_KEYS:
            problems.append(f"{year} q{number}: invalid answer key")
            continue
        if set(question.options) != set(_OPTION_KEYS):
            problems.append(f"{year} q{number}: options are incomplete")
            continue
        drafts.append(
            QuestionDraft(
                number=number,
                stem_en=question.stem_en,
                answer_key=question.answer_key,
                options=[
                    QuestionOptionDraft(
                        option_key=key,
                        ordinal=ordinal,
                        text_en=question.options[key],
                    )
                    for ordinal, key in enumerate(_OPTION_KEYS, start=1)
                ],
                explanation=question.explanation,
                explanation_source=question.explanation_source,
            )
        )
    if problems:
        return [], problems
    return drafts, []


__all__ = [
    "ParsedQuestion",
    "build_question_drafts",
    "load_part_a_questions",
    "parse_explanations",
    "parse_huangpishu_explanations",
    "parse_part_a_answers",
    "parse_part_a_questions",
    "parse_zhutijiexi_explanations",
    "part_a_numbers",
    "part_a_ranges",
    "range_for_text",
]
