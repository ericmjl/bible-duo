# Bible Duo

A minimal native SwiftUI reader for iPhone Duo, for people who want to read the Bible as prose and poetry, not study it. (Name decided in the bot brief.)

## Replaces

Opening a study app or a website just to read. This is a reading copy, not a commentary.

## Main jobs

1. Read a book as natural paragraphs and poetry, with no chapter or verse numbers on screen.
2. Keep reading when the device changes pose: cover (notebook, one page at a time), partially open (horizontal pages that stay off the fold), or fully open in portrait (continuous vertical scroll).
3. Change only the font size.

## Data

- Book: id, display name, title, and an ordered list of blocks.
- Block: a stable id, a kind (paragraph, poetry, heading, speaker, or list), the visible text or poetry lines, and a hidden chapter/verse ref used only as a reading anchor.
- Reading position: the current book, the visible block id, and a small offset inside that block.
- Preference: font size only.

The app ships a pre-parsed JSON bundle of the World English Bible Classic (public domain). It does not download text at runtime. It works offline. There are no accounts.

## Shape

A single-scene SwiftUI iOS 27.1 app for iPhone Duo. The system moves that scene to the outer display when the device is closed and back to the inner display when it opens.

Detect closed, partially open, and fully open with `onHingeChange` and `DeviceHinge.status`. Do layout with `GeometryProxy.reservedRegions` and the current size, not with a device name or the hinge angle.

## System hooks

None in version one. Font size and reading position are stored on device.

## Reference

Layout: the “Avoid the Crease” two-page reader in iPhone-Duo-by-Examples (MIT, used as a reference, not a fork). Text: World English Bible Classic from eBible.org. Look: system serif type, quiet margins, almost no chrome.

## Look

Native SwiftUI. System serif for the body text (the same idea as the crease example). No custom brand chrome. The page should look like a small book, not a tool.

## Not in version one

- Search, notes, highlights, bookmarks lists, or study tools
- Chapter and verse numbers, Strong’s numbers, footnotes, or cross-references on screen
- Red-letter text or other typographic study cues
- A second cover scene using `CameraCaptureAccessory` or `sceneAccessory`
- Accounts, sync, or internet
- Audio, widgets, or sharing
