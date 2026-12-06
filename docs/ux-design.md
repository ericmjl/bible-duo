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

A spread is two pages measured at the current font size. Lines break on spaces, and a page starts a new page at a line or paragraph boundary. A swipe moves forward or back one spread. Side by side, the swipe is horizontal. Stacked, the swipe is vertical. An odd last page leaves the second pane empty.

Occlusion regions that touch a pane edge crop that pane, so text misses the vertical bar.

## Keeping place across poses

Store a place, not a pixel:

1. The book id.
2. The id of the block.
3. A fraction through that block (0 at the first line, 1 at the last laid line).

On a pose or orientation change, measure the book again at the current font size, then:

- Vertical scroll: bring the line at that fraction near the top.
- Spread: open the spread whose pages contain that line. A page turn stores the first line of the new spread’s first page.

The place is held for the session. S-002 still has to write it to disk.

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

One control: **Smaller** and **Larger**. Persist it. There is no typeface picker, no theme list, and no settings screen.

In the vertical scroll the bar sits under the text, so the last line ends above it. On a spread the same strip is reserved on both pages and the buttons are visible only on the second page, so they never sit on the crease.

A comfortable default (body size in the system serif). A bounded range so a page cannot become one word or unreadably small.

## What the reader never sees

Chapter numbers, verse numbers, footnote markers, cross-references, Strong’s numbers, a search field, a highlighter, or a notes sheet. Headings that belong to the text (book title, “BOOK 1”, a psalm superscription, “Beloved” in the Song of Songs) do stay visible, because they are part of the writing, not apparatus.

## Accessibility

Dynamic Type can inform the default, but the in-app font size remains the one setting the reader can change. VoiceOver reads visible text only, with no verse numbers announced. Reduce Motion should replace page-flip flourishes with a simple cut. Text must remain selectable for system Speak Screen, but the app does not add its own study selection menu.
