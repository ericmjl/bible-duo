# UX design

The app is a reading surface with almost no chrome. One control changes font size. One control opens a short book list (after S-003). Nothing else competes with the text.

## Terms

| Term | Means | Not |
| --- | --- | --- |
| Book | One biblical book, such as Ruth or Psalms | chapter, passage, document |
| Block | A paragraph, a poetry stanza, a heading, a speaker label, or a list item | verse, pericope |
| Place | The block the reader is looking at, kept across poses and launches | scroll offset in points, “page 12” as a stored value |
| Cover | The outer display, used when the device is closed | a second accessory scene |
| Spread | Two pages, one on each side of the division, turned together | a two-column article that runs through the crease |
| Font size | The only setting | typeface, theme, margin, line-spacing controls |

Do not show the hidden chapter and verse ref that a block carries for place-keeping.

## Pose to layout

Read the division inside the current layout pass:

- `GeometryProxy.reservedRegions(kind: .division, options: .includeInactive)`
- `GeometryProxy.reservedRegions(kind: .occlusion)`

`includeInactive` is required. A fully open device’s division is inactive, and the default query returns nothing. Do not lay out from `DeviceHinge.angle`, `UIScreen`, or `UIDevice`.

| What you see | Layout |
| --- | --- |
| No division (closed cover, or a simulator that returns none) | Continuous vertical scroll |
| Portrait, division missing or inactive (fully open portrait) | Continuous vertical scroll |
| Landscape, including a fully open “tablet” pose | Two pages, one on each side of the vertical division, crease empty |
| Portrait with an active horizontal crease (partially open) | Two pages stacked, one on the top half and the next on the bottom, crease band empty |
| An active vertical crease | Two pages side by side, crease empty |

The closed cover has no division, so this build keeps the vertical scroll there. The notebook (one page at a time, S-004) is still later.

A vertical scroll is headings, paragraphs, poetry lines with indent, speaker labels, and list items. Poetry stays in lines. Blank stanza breaks come from separate poetry blocks.

A spread is two pages measured at the current font size. Each page is a text block inside its pane, with mirrored outer and inner margins (`PageMetrics` in `BibleDuoCore`). The panes are the screen halves on either side of the division, after the safe area and any occlusion. The visual gap at the crease, including the fold, stays about twice the outer margin: when the reserved frame is mostly margin, the text moves into that margin and stops at the fold line. Top and bottom margins match, and both pages share the same block height. A page fills that block, breaking between lines. A paragraph may continue on the next page. Only the last page of the book may be short. If a pane is wider than 34 em, the line is capped and centered in the page.

The opening page starts the title a little lower, with space under "The Book of" / "Ruth" before the first paragraph.

A swipe moves forward or back one spread. Side by side, the swipe is horizontal. Stacked, the swipe is vertical. An odd last page leaves the second pane empty. Stacked pages use the same rules, mirrored around the horizontal crease. The portrait column uses a smaller side margin and the same measure cap.

## Keeping place across poses

Store a place, not a pixel:

1. The book id.
2. The id of the block.
3. A fraction through that block (0 at the first line, 1 at the last laid line).

On a pose or orientation change, measure the book again at the current font size, then:

- Vertical scroll: bring the line at that fraction near the top.
- Spread: open the spread whose pages contain that line. A page turn stores the first line of the new spread’s first page.

The place is held for the session. S-002 still has to write it to disk.

## Font size

One control: **Smaller** and **Larger**. Persist it. There is no typeface picker, no theme list, and no settings screen.

The reading surface has no permanent bar. A tap on the text shows the controls, and they fade after a few seconds. On a spread, Smaller sits at the bottom of the left page and Larger at the bottom of the right page, so neither one crosses the crease. In the portrait scroll they sit together at the bottom. There is no divider.

A comfortable default (body size in the system serif). A bounded range so a page cannot become one word or unreadably small.

## What the reader never sees

Chapter numbers, verse numbers, footnote markers, cross-references, Strong’s numbers, a search field, a highlighter, or a notes sheet. Headings that belong to the text (book title, “BOOK 1”, a psalm superscription, “Beloved” in the Song of Songs) do stay visible, because they are part of the writing, not apparatus.

## Accessibility

Dynamic Type can inform the default, but the in-app font size remains the one setting the reader can change. VoiceOver reads visible text only, with no verse numbers announced. Reduce Motion should replace page-flip flourishes with a simple cut. Text must remain selectable for system Speak Screen, but the app does not add its own study selection menu.
