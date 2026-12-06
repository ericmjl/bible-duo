"""Checks for the USFM reader parser and the committed bundle."""

from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path
from types import ModuleType

import pytest

ROOT = Path(__file__).resolve().parents[1]


def load_parser() -> ModuleType:
    """Load ``tools/parse_usfm.py`` without installing it.

    :returns: The parser module.
    """
    path = ROOT / "tools" / "parse_usfm.py"
    spec = importlib.util.spec_from_file_location("parse_usfm", path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"unable to load {path}")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


PARSER = load_parser()

SAMPLE = """
\\id RUT
\\h Ruth
\\toc1 The Book of Ruth
\\mt2 The Book of
\\mt1 Ruth
\\c 1
\\p
\\v 1 Alpha \\w beta|strong="H1"\\w* gamma.\\f + \\fr 1:1 \\ft Hidden.\\f* \\x - \\xo 1:1 \\xt Gen 1:1\\x*
\\v 2 \\wj Delta\\wj* epsilon.
\\c 2
\\nb zeta
\\q1 Line one
\\q2 Line two
\\q3 Line three
\\b
\\q1 Next stanza
\\sp Beloved
\\li1 A list item
"""


def visible_chunks(book: dict) -> list[str]:
    """Collect the strings a reader would show.

    :param book: One parsed book.
    :returns: Visible strings, in order.
    """
    chunks: list[str] = []
    for block in book["blocks"]:
        if "text" in block:
            chunks.append(block["text"])
        for line in block.get("lines") or []:
            chunks.append(line["text"])
    return chunks


def test_visible_text_drops_apparatus_and_keeps_poetry_indents() -> None:
    """Footnotes, cross-references, and Strong's attributes stay out of the text."""
    book = PARSER.parse_usfm(SAMPLE, filename="09-RUTeng-web.usfm")
    blocks = book["blocks"]
    assert [block["kind"] for block in blocks] == [
        "heading",
        "heading",
        "paragraph",
        "poetry",
        "poetry",
        "speaker",
        "list",
    ]
    assert blocks[0]["text"] == "The Book of"
    assert blocks[0]["level"] == 2
    assert blocks[1]["text"] == "Ruth"
    assert blocks[2]["text"] == "Alpha beta gamma. Delta epsilon. zeta"
    assert [(line["indent"], line["text"]) for line in blocks[3]["lines"]] == [
        (1, "Line one"),
        (2, "Line two"),
        (3, "Line three"),
    ]
    assert blocks[4]["lines"] == [{"indent": 1, "text": "Next stanza"}]
    assert blocks[5]["text"] == "Beloved"
    assert blocks[6]["kind"] == "list"
    assert blocks[6]["text"] == "A list item"
    visible = "\n".join(visible_chunks(book))
    assert "Hidden" not in visible
    assert "strong=" not in visible
    assert "Gen 1:1" not in visible
    assert "\\" not in visible
    assert "beta" in visible
    assert "Delta" in visible


def test_unknown_marker_fails() -> None:
    """An unrecognized line marker stops the parse."""
    with pytest.raises(ValueError, match="unhandled line marker"):
        PARSER.parse_usfm("\\id RUT\n\\z nope\n", filename="RUT.usfm")


def test_bundled_ruth_has_no_apparatus() -> None:
    """The committed Ruth file has no USFM markers in visible text."""
    book = json.loads((ROOT / "text/bundle/books/RUT.json").read_text(encoding="utf-8"))
    assert book["id"] == "RUT"
    assert len(book["blocks"]) == 44
    visible = "\n".join(visible_chunks(book))
    assert "\\" not in visible
    assert "strong=" not in visible
    assert book["blocks"][0]["text"] == "The Book of"
    assert book["blocks"][1]["text"] == "Ruth"


def test_bundled_psalms_keep_line_indents() -> None:
    """Psalm lines keep indent levels 1, 2, or 3."""
    book = json.loads((ROOT / "text/bundle/books/PSA.json").read_text(encoding="utf-8"))
    indents: set[int] = set()
    for block in book["blocks"]:
        if block["kind"] != "poetry":
            continue
        assert block["lines"]
        for line in block["lines"]:
            assert line["indent"] in {1, 2, 3}
            assert "\\" not in line["text"]
            assert "strong=" not in line["text"]
            indents.add(line["indent"])
    assert 1 in indents
    assert 2 in indents
