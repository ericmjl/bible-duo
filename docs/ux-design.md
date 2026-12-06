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
| No division, portrait (closed cover) | One notebook page at a time |
| No division, landscape | Continuous vertical scroll |
| Portrait, inactive division (fully open portrait) | Continuous vertical scroll |
| Landscape, including a fully open “tablet” pose | Two pages, one on each side of the vertical division, crease empty |
| Portrait with an active horizontal crease (partially open) | Two pages stacked, one on the top half and the next on the bottom, crease band empty |
| An active vertical crease | Two pages side by side, crease empty |

A closed cover is portrait and has no division. That pose is a notebook: one page at a time, with the same side margins and the same chapter-opening space as the portrait column. Landscape with no division stays a vertical scroll, so a simulator that drops the division does not invent a crease.

A vertical scroll is headings, paragraphs, poetry lines with indent, speaker labels, and list items. Poetry stays in lines. Blank stanza breaks come from separate poetry blocks. It is a normal scrolling view: the text keeps moving after a flick, and it does not snap to a page. The line at the top of the scroll is the place. The opening title keeps its top margin; the scroll does not pin that first line under the status bar.

A spread is two pages measured at the current font size. Each page is a text block inside its pane, with mirrored outer and inner margins (`PageMetrics` in `BibleDuoCore`). Side by side, the two pages are the same width and meet at the fold, after the safe area and any occlusion. A safe-area inset on one side shortens both pages, so the outer margins still match. The gap at the crease is twice the inner margin, and the text stops at the fold line. When the line would pass 34 em, it stops there and the extra space stays in the gutter. Stacked pages center that capped column in the width the two panes share. Top and bottom margins match, and both pages share the same block height and the same baseline, so their last lines line up. A page fills that block, breaking between lines. A paragraph may continue on the next page. Only the last page of the book may be short.

The opening page starts the title a little lower, with space under "The Book of" / "Ruth" before the first paragraph.

Side by side, a page curl turns the spread. The two pages meet at the fold, and a swipe or a tap on an outer edge turns one leaf. The last odd page leaves the right side blank. A stacked portrait spread cannot use that curl: a page curl's spine is vertical, and this crease is horizontal, so the spread slides vertically instead. Both panes stay on screen, and the text column is centered in the width the two panes share. Reduce Motion uses the slide in every pose, including the cover. The cover curls one page at a time from the left edge. A tap in the middle of a page shows the font controls.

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

Dynamic Type can inform the default, but the in-app font size remains the one setting the reader can change. VoiceOver reads visible text only, with no verse numbers announced. Reduce Motion replaces the page curl with a slide. Text must remain selectable for system Speak Screen, but the app does not add its own study selection menu.
