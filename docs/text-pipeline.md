# Text pipeline

The app reads a pre-parsed JSON bundle, not USFM at runtime.

## Source

- Package: World English Bible Classic, USFM, https://eBible.org/Scriptures/eng-web_usfm.zip (saved as `text/eng-web_usfm.zip`, unzipped to `text/usfm/`). The files in this copy are dated 24 Nov 2026.
- This is the Classic edition: the preface says it translates God’s proper name in the Old Testament as “Yahweh.” Other WEB editions may say “LORD.”
- The HTML that ships in the zip (`text/usfm/copr.htm`) calls it “the Classic World English Bible with the full ecumenical book set.” Besides the 66 Protestant books, the package includes deuterocanonical books (Tobit through 4 Maccabees, Greek Daniel, Psalm 151, and so on), plus a Preface (`FRT`) and a Glossary (`GLO`).

## License and trademark

From https://ebible.org/engwebp/copyright.htm and the copy of that notice in `text/usfm/copr.htm`:

The World English Bible is in the public domain. It is not copyrighted. You may copy, publish, distribute, sell, or quote it.

“World English Bible” is a trademark of eBible.org. If we change the actual wording, we must not call the result the World English Bible. Parsing USFM into JSON, stripping apparatus, and hiding verse numbers in the UI does not change the biblical wording, so the name still applies. Do not rewrite verses.

The 2020 stable text edition is the one in this package.

## Markers actually used in this package

Line-start markers seen across the 83 USFM files, with counts:

`\v` 38058, `\q2` 13237, `\q1` 10094, `\p` 9254, `\c` 1402, `\b` 1070, `\d` 139, `\ili` 98, `\mt1` 84, `\id`/`\h`/`\toc1`/`\toc2`/`\toc3` 83, `\m` 83, `\li1` 72, `\ide` 67, `\pi1` 64, `\mt2` 41, `\ip` 37, `\sp` 33, `\is1` 9, `\mt3`/`\mi`/`\q3` 7, `\nb` 6, `\ms1`/`\s1` 5, `\cl`/`\pc`/`\cp` 1.

Inline markers that matter:

- `\w word|strong="…"\w*` and nested `\+w … \+w*` (639,570 pairs): Strong’s attributes. Unwrap to the surface word.
- `\f … \f*` with `\fr`/`\ft`/`\fqa`/`\fq` (1,855 footnotes): strip entirely, including nested `\+bk` and `\+wh`.
- `\x … \x*` with `\xo`/`\xt` (363 cross-references): strip.
- `\wj … \wj*` (2,290): words of Jesus. Keep the words, drop the marker (no red letter).
- `\qs … \qs*` (74): keep the word “Selah.”
- `\bk` and `\k`: book and glossary keywords; unwrap. Glossary is not shipped in the reader bundle for version one.

A few verse tags are ranges, such as `\v 15-16` in Sirach. The parser stores the first number as the hidden ref.

## What the parser keeps and drops

Proof parser: `tools/parse_usfm.py`. Run it with `uv run`, not a global pip or Python install:

```bash
uv run python tools/parse_usfm.py \
  --input-dir text/usfm \
  --output-dir text/bundle \
  --only RUT PSA
```

The whole corpus also parses cleanly (83 files, including front matter). Use the same command without `--only` when we are ready to ship every book.

Keeps:

- Paragraphs (`\p`, `\m`, `\mi`, `\pi1`, `\pc`, `\ip`).
- `\nb` (no break at a chapter boundary) continues the previous paragraph, so a chapter change does not force a visual break.
- Poetry lines (`\q1`, `\q2`, `\q3`) with an indent. Consecutive lines form one stanza. `\b` starts a new stanza. A new `\c` also starts a new stanza, so Psalm 1 and Psalm 2 are not glued together.
- Headings: `\mt*`, `\ms1` (for example “BOOK 1”), `\s1`, `\d` (psalm superscriptions).
- Speaker labels (`\sp`) in the Song of Songs, as their own blocks.
- List items (`\li1`, `\ili`).

Drops from the visible text:

- `\c` and `\v` (and `\cl`/`\cp`). The first verse that appears in a block is stored as a hidden `ref`, for place-keeping only.
- Footnotes, cross-references, and Strong’s attributes.

## Bundle format

Proposed ship format: one catalog plus one JSON file per book.

```
text/bundle/
  catalog.json
  books/RUT.json
  books/PSA.json
  …
```

`catalog.json` lists translation metadata, the license line, and each book’s id, name, title, relative file, section (`old-testament`, `new-testament`, `deuterocanon`, or `front`), and block counts.

Each book file looks like this (shortened):

```json
{
  "id": "RUT",
  "name": "Ruth",
  "title": "The Book of Ruth",
  "blocks": [
    { "id": "RUT.0002", "kind": "heading", "level": 1, "text": "Ruth", "ref": { "chapter": 0, "verse": 0 } },
    {
      "id": "RUT.0003",
      "kind": "paragraph",
      "text": "In the days when the judges judged, there was a famine in the land. …",
      "ref": { "chapter": 1, "verse": 1 }
    }
  ]
}
```

A poetry block uses `lines` instead of `text`:

```json
{
  "id": "PSA.0003",
  "kind": "poetry",
  "ref": { "chapter": 1, "verse": 1 },
  "lines": [
    { "indent": 1, "text": "Blessed is the man who doesn’t walk in the counsel of the wicked," },
    { "indent": 2, "text": "nor stand on the path of sinners," },
    { "indent": 2, "text": "nor sit in the seat of scoffers;" }
  ]
}
```

Kinds: `heading`, `paragraph`, `poetry`, `speaker`, `list`. Block ids are stable for a given parser version (`BOOK.0001`, …). The Swift app should treat `id` as the place-keeping key and ignore `ref` in the UI.

Proof output now in the tree: `text/bundle/books/RUT.json` (44 blocks: 2 headings, 42 paragraphs) and `text/bundle/books/PSA.json` (398 blocks, including 253 poetry stanzas, headings such as “BOOK 1”, psalm superscriptions, and “Selah” kept in the line).

## What the app ships

The generated JSON is the text the app ships. Commit it. The app reads that bundle offline.

`text/eng-web_usfm.zip` and `text/usfm/` stay gitignored. The zip stores `*.usfm` at its root (this copy is dated 24 Nov 2026). Regenerate with `uv run`, which leaves system site-packages untouched:

```bash
curl -L -o text/eng-web_usfm.zip https://eBible.org/Scriptures/eng-web_usfm.zip
mkdir -p text/usfm
unzip -o text/eng-web_usfm.zip "*.usfm" -d text/usfm
uv run python tools/parse_usfm.py \
  --input-dir text/usfm \
  --output-dir text/bundle
```

The iOS target copies the `text/bundle` folder into the app (folder reference). `catalog.json` and every book JSON under `books/` ship together. The reader opens Ruth by the path in the catalog. Commit the other books before the book list (S-003), using the command above with no `--only`.

The reader for version one lists books whose `section` is `old-testament` or `new-testament`. Deuterocanon JSON may be committed with that full bundle and stay off the list until you ask for it. Preface (`FRT`) and Glossary (`GLO`) stay out of the reader.

The iPhone Duo examples app is a reference only. `reference/` stays gitignored.
