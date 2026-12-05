# UX design

The app is a reading surface with almost no chrome. One control changes font size. One control opens a short book list (after S-003). Nothing else competes with the text.

## Terms

| Term | Means | Not |
| --- | --- | --- |
| Book | One biblical book, such as Ruth or Psalms | chapter, passage, document |
| Block | A paragraph, a poetry stanza, a heading, a speaker label, or a list item | verse, pericope |
| Place | The block the reader is looking at, kept across poses and launches | scroll offset in points, “page 12” as a stored value |
| Cover | The outer display, used when the device is closed | a second accessory scene |
| Spread | Two pages shown on either side of an active fold | a two-column article that runs through the crease |
| Font size | The only setting | typeface, theme, margin, line-spacing controls |

Do not show the hidden chapter and verse ref that a block carries for place-keeping.

## Three reading modes

Detect pose with `DeviceHinge.status` (closed, partially open, fully open). Lay out from size and `GeometryProxy.reservedRegions`, never from the hinge angle or from a device name.

### Cover (device closed)

The system has already moved the main scene to the outer display. Treat that small screen as a notebook: one page at a time.

- Paginate the current book into pages from the current font size and the usable area (safe area and the vertical bar included).
- Turn the page with a horizontal swipe. A tap on the trailing half can go forward, a tap on the leading half back, if that stays reliable with the vertical bar; swipe alone is enough for version one.
- No continuous vertical scroll on this screen. The point is a small page you finish and turn.
- Keep chrome off the page: font size and the book list hide until a single light tap on a margin, or sit in a short fade-out bar. Prefer hidden controls over a permanent toolbar.

### Partially open, inner display

Read like a horizontal, paged book. Keep every line of text out of the fold.

- Query the *active* `.division` reserved region (default `reservedRegions(kind: .division)`).
- Copy “Avoid the Crease”: if the division is vertical, put one page in `0..<minX` and one page in `maxX..<width`, and leave the reserved frame empty. If the division is horizontal (tabletop), stack one page above and one below, unless Eric chooses to defer tabletop.
- Page by swipe along the long axis of the pages (horizontally in book pose). A spread advances together, like a printed opening, rather than sliding one column independently.
- When the device is fully open, the division becomes inactive and this mode ends. Do not keep a gap down the middle of a flat screen.

### Fully open, portrait

A continuous vertical scroll of the book’s blocks: headings, paragraphs, poetry lines with indent, speaker labels, list items.

- Poetry stays in lines (indent 1, 2, or 3), not reflowed as a single prose paragraph.
- Blank stanza breaks come from separate poetry blocks, not from a visible “chapter” rule.
- This is the mode S-001 ships first.

Landscape fully open is not a separate product mode in version one. If the inner display is wide and there is no active division, keep the vertical scroll and use a readable measure (a maximum line length, centered), so a line does not stretch across the whole width.

## Keeping place across poses

Store a place, not a pixel:

1. The book id.
2. The id of the first fully visible block (or the block that occupies the top of the page).
3. A fraction through that block (0 at the first line, 1 at the end), so a long paragraph can land in the same neighborhood after a reflow.

On a pose change, rebuild the layout for the new size, then:

- Vertical scroll: scroll that block to near the top, then apply the fraction.
- Cover or spread: choose the page or spread that contains that block, and put the block on the first page of that opening if it would otherwise straddle a break.

Do not try to keep a mid-line pixel match. A paragraph-level landing is enough, and it survives font-size changes too.

Save the same place when the app goes to the background, so S-002 can restore it.

## Font size

One control: larger and smaller, or a short slider. Persist it. There is no typeface picker, no theme list, and no settings screen with other rows.

A comfortable default (body size in the system serif). A bounded range so a page cannot become one word or unreadably small.

## What the reader never sees

Chapter numbers, verse numbers, footnote markers, cross-references, Strong’s numbers, a search field, a highlighter, or a notes sheet. Headings that belong to the text (book title, “BOOK 1”, a psalm superscription, “Beloved” in the Song of Songs) do stay visible, because they are part of the writing, not apparatus.

## Accessibility

Dynamic Type can inform the default, but the in-app font size remains the one setting the reader can change. VoiceOver reads visible text only, with no verse numbers announced. Reduce Motion should replace page-flip flourishes with a simple cut. Text must remain selectable for system Speak Screen, but the app does not add its own study selection menu.
