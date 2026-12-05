#!/usr/bin/env python3
"""Parse World English Bible Classic USFM into reading-app JSON.

Strips chapter/verse markers, footnotes, cross-references, and Strong's
word attributes. Keeps paragraphs, poetry lines, headings, and speakers.

Run with: uv run python tools/parse_usfm.py --help
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

FOOTNOTE_RE = re.compile(r"\\f\b.*?\\f\*", re.DOTALL)
XREF_RE = re.compile(r"\\x\b.*?\\x\*", re.DOTALL)
# \w word|key="value"\w* and nested \+w ... \+w*
WORD_RE = re.compile(r"\\(?:\+)?w\s+([^\\|\\]+?)(?:\|[^\\]*?)?\\(?:\+)?w\*")
# Remaining character-style wrappers; keep the inner text.
CHAR_OPEN_RE = re.compile(r"\\(?:\+)?(?:wj|qs|bk|k|nd|add|bd|it|em|wh)(?!\*)\s*")
CHAR_CLOSE_RE = re.compile(r"\\(?:\+)?(?:wj|qs|bk|k|nd|add|bd|it|em|wh)\*")
# Any leftover USFM token, so we can fail loudly if one slips through.
LEFTOVER_RE = re.compile(r"\\[a-zA-Z]+\*?" )

METADATA_MARKERS = {"id", "ide", "h", "toc1", "toc2", "toc3", "cl", "cp"}
HEADING_MARKERS = {
    "mt": 1,
    "mt1": 1,
    "mt2": 2,
    "mt3": 3,
    "ms1": 1,
    "s1": 2,
    "is1": 2,
    "d": 3,
}
PARAGRAPH_MARKERS = {"p", "m", "mi", "pi1", "pc", "ip"}
# \nb means "no break" at a chapter boundary: continue the previous paragraph.
POETRY_MARKERS = {"q1": 1, "q2": 2, "q3": 3}
LIST_MARKERS = {"li1", "ili"}


def clean_inline(text: str) -> str:
    text = FOOTNOTE_RE.sub("", text)
    text = XREF_RE.sub("", text)
    text = WORD_RE.sub(r"\1", text)
    text = CHAR_CLOSE_RE.sub("", text)
    text = CHAR_OPEN_RE.sub("", text)
    leftover = LEFTOVER_RE.findall(text)
    if leftover:
        raise ValueError(f"unhandled USFM markers left in text: {leftover[:8]!r} in {text[:200]!r}")
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r" *\n *", "\n", text)
    return text.strip()


def split_marker(line: str) -> tuple[str | None, str]:
    if not line.startswith("\\"):
        return None, line
    match = re.match(r"\\([a-zA-Z0-9]+)\s*(.*)$", line)
    if not match:
        return None, line
    return match.group(1), match.group(2)


def parse_usfm(source: str, filename: str = "") -> dict:
    book_id = ""
    name = ""
    title = ""
    chapter = 0
    verse = 0
    blocks: list[dict] = []
    current: dict | None = None
    seq = 0

    def ref() -> dict:
        return {"chapter": chapter, "verse": verse}

    def block_id() -> str:
        nonlocal seq
        seq += 1
        return f"{book_id}.{seq:04d}"

    def flush() -> None:
        nonlocal current
        if current is None:
            return
        kind = current["kind"]
        if kind == "poetry":
            if not current["lines"]:
                current = None
                return
        elif not current.get("text"):
            current = None
            return
        blocks.append(current)
        current = None

    def start_paragraph(kind: str = "paragraph") -> dict:
        nonlocal current
        flush()
        current = {
            "id": block_id(),
            "kind": kind,
            "text": "",
            "ref": ref(),
        }
        return current

    def start_poetry() -> dict:
        nonlocal current
        if current is None or current["kind"] != "poetry":
            flush()
            current = {
                "id": block_id(),
                "kind": "poetry",
                "lines": [],
                "ref": ref(),
            }
        return current

    def append_text(chunk: str) -> None:
        nonlocal current
        chunk = clean_inline(chunk)
        if not chunk:
            return
        if current is None:
            start_paragraph()
        assert current is not None
        if current["kind"] == "poetry":
            # Trailing text on a poetry marker already went to the line.
            # Loose text after a verse marker mid-stanza is rare; append to last line.
            if current["lines"]:
                last = current["lines"][-1]
                last["text"] = (last["text"] + " " + chunk).strip()
            else:
                current["lines"].append({"indent": 1, "text": chunk})
            return
        if current.get("text"):
            current["text"] = (current["text"] + " " + chunk).strip()
        else:
            current["text"] = chunk

    for raw in source.splitlines():
        line = raw.rstrip()
        if not line.strip():
            continue
        marker, rest = split_marker(line)
        if marker is None:
            append_text(rest)
            continue

        if marker == "id":
            book_id = rest.split()[0]
            continue
        if marker == "h":
            name = clean_inline(rest) or name
            continue
        if marker == "toc1":
            title = clean_inline(rest) or title
            continue
        if marker in {"toc2", "toc3", "ide", "cl", "cp"}:
            continue
        if marker == "c":
            chapter = int(rest.split()[0])
            verse = 0
            # A new chapter must not glue two poems (or psalms) into one stanza.
            # Prose paragraphs may continue across a chapter; only poetry is flushed.
            if current is not None and current["kind"] == "poetry":
                flush()
            continue
        if marker == "v":
            parts = rest.split(None, 1)
            label = parts[0]
            # Verses are usually "1"; a few places use a range such as "15-16".
            verse = int(label.split("-", 1)[0])
            # Poetry often opens with \q1 before \v, so the block was born at verse 0.
            if current is not None and current["ref"]["verse"] == 0 and verse > 0:
                current["ref"] = ref()
            remainder = parts[1] if len(parts) > 1 else ""
            if remainder.strip():
                append_text(remainder)
            continue
        if marker in HEADING_MARKERS:
            flush()
            text = clean_inline(rest)
            if text:
                blocks.append({
                    "id": block_id(),
                    "kind": "heading",
                    "level": HEADING_MARKERS[marker],
                    "text": text,
                    "ref": ref(),
                })
            continue
        if marker == "sp":
            flush()
            text = clean_inline(rest)
            if text:
                blocks.append({
                    "id": block_id(),
                    "kind": "speaker",
                    "text": text,
                    "ref": ref(),
                })
            continue
        if marker == "b":
            # End the current poetry stanza so the next q-line starts a new one.
            if current is not None and current["kind"] == "poetry":
                flush()
            continue
        if marker == "nb":
            # Continue the previous paragraph across a chapter boundary.
            if current is None or current["kind"] != "paragraph":
                # If we already flushed, reopen the last paragraph when possible.
                if blocks and blocks[-1]["kind"] == "paragraph":
                    current = blocks.pop()
                else:
                    start_paragraph()
            if rest.strip():
                append_text(rest)
            continue
        if marker in PARAGRAPH_MARKERS:
            start_paragraph("paragraph")
            if rest.strip():
                append_text(rest)
            continue
        if marker in POETRY_MARKERS:
            stanza = start_poetry()
            text = clean_inline(rest)
            stanza["lines"].append({"indent": POETRY_MARKERS[marker], "text": text})
            continue
        if marker in LIST_MARKERS:
            start_paragraph("list")
            if rest.strip():
                append_text(rest)
            continue
        raise ValueError(f"unhandled line marker \\{marker} in {filename}")

    flush()

    if not title:
        title = name or book_id
    if not name:
        name = title or book_id

    return {
        "id": book_id,
        "name": name,
        "title": title,
        "blocks": blocks,
    }


def parse_file(path: Path) -> dict:
    return parse_usfm(path.read_text(encoding="utf-8"), filename=path.name)


def write_json(data: dict, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def catalog_entry(book: dict, filename: str, section: str) -> dict:
    kinds = {}
    for block in book["blocks"]:
        kinds[block["kind"]] = kinds.get(block["kind"], 0) + 1
    return {
        "id": book["id"],
        "name": book["name"],
        "title": book["title"],
        "file": filename,
        "section": section,
        "block_count": len(book["blocks"]),
        "kinds": kinds,
    }


def section_for(filename: str, book_id: str) -> str:
    if book_id in {"FRT", "GLO"}:
        return "front"
    # File prefixes in this package: 02-40 OT, 41-66 deuterocanon, 70-96 NT.
    match = re.match(r"(\d+)-", filename)
    if match:
        number = int(match.group(1))
        if 2 <= number <= 40:
            return "old-testament"
        if 41 <= number <= 66:
            return "deuterocanon"
        if 70 <= number <= 96:
            return "new-testament"
    return "other"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="One USFM file")
    parser.add_argument("--output", type=Path, help="JSON output path for --input")
    parser.add_argument("--input-dir", type=Path, help="Directory of *.usfm files")
    parser.add_argument("--output-dir", type=Path, help="Bundle directory (writes books/ and catalog.json)")
    parser.add_argument("--only", nargs="*", help="Book ids to include, e.g. RUT PSA")
    args = parser.parse_args(argv)

    if args.input:
        book = parse_file(args.input)
        out = args.output or Path(f"{book['id']}.json")
        write_json(book, out)
        print(f"wrote {out} ({len(book['blocks'])} blocks)", file=sys.stderr)
        return 0

    if args.input_dir and args.output_dir:
        books_dir = args.output_dir / "books"
        catalog_books = []
        only = {item.upper() for item in args.only} if args.only else None
        for path in sorted(args.input_dir.glob("*.usfm")):
            if only:
                first = path.read_text(encoding="utf-8").splitlines()[0]
                bid = first.split()[1] if first.startswith("\\id ") else ""
                if bid not in only:
                    continue
            book = parse_file(path)
            if only and book["id"] not in only:
                continue
            filename = f"{book['id']}.json"
            write_json(book, books_dir / filename)
            catalog_books.append(catalog_entry(book, f"books/{filename}", section_for(path.name, book["id"])))
            print(f"wrote {filename} ({len(book['blocks'])} blocks)", file=sys.stderr)
        catalog = {
            "translation": "World English Bible Classic",
            "edition": "2020 stable text",
            "source": "https://eBible.org/Scriptures/eng-web_usfm.zip",
            "source_dated": "2026-11-24",
            "license": "Public Domain. “World English Bible” is a trademark of eBible.org. If the wording is changed, do not call the result the World English Bible.",
            "license_url": "https://ebible.org/engwebp/copyright.htm",
            "books": catalog_books,
        }
        write_json(catalog, args.output_dir / "catalog.json")
        print(f"wrote catalog.json ({len(catalog_books)} books)", file=sys.stderr)
        return 0

    parser.error("provide --input or both --input-dir and --output-dir")
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
