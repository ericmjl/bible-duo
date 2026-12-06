# User stories

Build these in order, one story per commit, as in the BAMA improve-loop (adapted for iOS: verify in the iPhone Duo simulator, not with the Mac snapshot scripts). Status: todo, doing, done, or dropped.

Filenames here differ from BAMA’s `docs/STORIES.md` on purpose: the bot brief asked for `docs/user-stories.md`.

## M1 Core loop

A person can open the app on the iPhone Duo simulator and read one book in vertical scroll, at a size they choose. The place they were reading survives a restart.

### S-001 Read one book as unnumbered paragraphs in vertical scroll, and set the font size
As a reader, I open the app and read Ruth as ordinary paragraphs in a continuous vertical scroll. I can make the text larger or smaller. I never see chapter numbers, verse numbers, footnotes, or Strong’s numbers.
Depends: none
Acceptance:
- [manual] On the iPhone Duo simulator, fully open, portrait, Ruth is a vertical scroll of serif paragraphs (and any book title heading).
- [manual] There is no chapter number, verse number, footnote, or study control on screen.
- [manual] The only setting is font size. Changing it reflows the text and stays in effect after I leave and come back.
- [unit] The bundled Ruth JSON has no `\` markers and no `strong=` attributes in visible text.
Status: doing
UX: See `docs/ux-design.md`, vertical-open mode. Surface: the reading view itself, plus one small font-size control.

Linux: `uv run pytest` and `swift test` cover the unit line, font-size bounds, poetry indents, and `ReadingPlace`. The manual checks above still need the iPhone Duo simulator.

### S-002 Keep my place in a book after I leave the app
As a reader, I close the app mid-Ruth and open it later. I am back at the same paragraph, at the same font size.
Depends: S-001
Acceptance:
- [manual] Kill and relaunch the app: the same block is at the top of the scroll, and the font size is unchanged.
- [unit] The stored position is a book id, a block id, and an offset, not a pixel y-value alone.
Status: todo

### S-003 Open a different book from a short list
As a reader, I pick Psalms from a short book list and read it, then return to Ruth at the place I left.
Depends: S-002
Acceptance:
- [manual] A tiny book list (not a search field) lets me open Psalms or Ruth.
- [manual] Poetry in Psalms is indented by line, not run as a prose paragraph.
- [manual] Each book remembers its own place.
Status: todo
UX: Surface: a simple list or sheet reached from one control. Not a sidebar of study tools.

## M2 Pose-aware reading

The same text and the same place work on the cover, across the fold, and in a full portrait scroll.

### S-004 Read on the cover as a notebook, one page at a time
As a reader, I close the device (or use the simulator’s closed pose) and read on the front screen one page at a time, by turning a page, not by scrolling a long column.
Depends: S-001
Acceptance:
- [manual] Closed pose uses the main scene on the outer display. The app does not use `CameraCaptureAccessory` or `sceneAccessory`.
- [manual] One page of text is visible. A swipe or tap shows the next or previous page.
- [manual] No text is clipped by the vertical bar or the safe area.
- [manual] Chapter and verse numbers are still hidden.
Status: todo
UX: See `docs/ux-design.md`, cover mode.

### S-005 Read on the partially open inner display without text in the fold
As a reader, I open the device part way, like a book, and read in a horizontal paged scroll. Text stays out of the crease.
Depends: S-004
Acceptance:
- [manual] Layout uses `reservedRegions(kind: .division, options: .includeInactive)`, not the hinge angle.
- [manual] With a vertical fold, a page sits on each side of the fold. No word crosses the reserved frame.
- [manual] I can page horizontally, one spread at a time.
- [manual] Fully open portrait returns to the vertical scroll. Fully open landscape keeps a spread around the inactive division.
Status: todo
UX: See `docs/ux-design.md`, partially-open mode.

### S-006 Keep my place when the pose changes
As a reader, I fold or unfold the device while reading. I am still at the same paragraph or poetry stanza, even though the layout changed.
Depends: S-004, S-005
Acceptance:
- [manual] From vertical scroll to cover pages, the same block is on the page I see.
- [manual] From cover pages to a two-page inner spread, that block is on the spread.
- [manual] From a spread back to vertical scroll, that block is near the top of the viewport.
- [manual] Font size is unchanged by the pose change.
Status: todo
UX: See `docs/ux-design.md`, keeping place.

### S-007 Decide what happens in tabletop pose
As a reader, if I fold the inner display like a laptop (horizontal fold), the text still stays off the fold and I do not lose my place.
Depends: S-005
Acceptance:
- [manual] Follows the product choice in `docs/ux-design.md` (default proposal: two stacked pages, same as Avoid the Crease’s horizontal-fold branch).
- [manual] Text does not sit in the active division region.
Status: todo
Note: Stacked pages for an active horizontal crease are in the reader. The simulator still has to confirm that pose. The cover notebook (S-004) is still later: a closed device has no division, so it keeps the vertical scroll.

## Later

- Include or hide the deuterocanonical books that ship in the WEB Classic package.
- A slightly richer book list (sections: Old Testament, New Testament, and optionally Deuterocanon).
- Optional iCloud of font size and reading position.

## Dropped

- Search, notes, highlights, bookmarks as a study list, commentary, or dictionaries.
- On-screen chapter and verse numbers.
- Footnotes and cross-references as tappable study apparatus.
- Red-letter words of Jesus.
- Cover-display camera accessories.
- Accounts, analytics, and onboarding tours.
