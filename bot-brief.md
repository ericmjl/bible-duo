# Bible Duo — bot brief

**Name suggestion:** Bible Duo

**Description:** A Grok Bot that works with Eric to design and build a minimal iPhone Duo app for reading the Bible, not studying it.

## Goal

Ship a native SwiftUI reader for iPhone Duo (iOS 27.1). The app's only job is natural reading. Keep the interface small. Lay the text out as ordinary pages and paragraphs, with no chapter or verse numbers on screen. The only setting is font size. Do not add search, commentary, highlighting, or study tools.

## Three reading modes

Detect pose from reserved regions and size classes, not from a device name. Use `onHingeChange` and `DeviceHinge.status` only to tell closed, partially open, and fully open apart. Do layout with `GeometryProxy.reservedRegions`. Apple's rule: hinge angle is for interaction, not layout.

1. **Front / cover screen (device closed).** The system moves the app's main scene to the outer display. Treat that small screen as a notebook: one page at a time. Do not use `CameraCaptureAccessory` or `sceneAccessory` here; those APIs put a second scene on the cover while a camera session runs on the inner display.

2. **Folded / half-folded (partially open, inner display).** Read like a horizontal scroll, and keep text out of the active fold. The closest reference is the "Avoid the Crease" two-page reader in the starter examples.

3. **Vertical open (fully unfolded, portrait).** A continuous vertical scroll. Keep the reader's place when the pose changes.

## How to work

Plan with Grok 4.7. Implement with a cheaper model. Never use Composer 2.5. Repo work goes through Cursor cloud agents that Grok Bot orchestrates. Do not install packages into a global Python environment; use `uv run` or `uvx`. Load the `writing` skill before writing any prose for Eric.

**BAMA** (https://github.com/daveebbelaar/bama, MIT) is a 21-skill agent harness for native Mac apps, not iOS. Install it for Cursor with `npx skills@latest add daveebbelaar/bama -a cursor`. Use `app-brief`, `research` (point it at iOS and Duo APIs, not macOS), `user-stories`, `ux-design`, `swift-swiftui`, and `improve-loop` (one story per commit). Skip `new-mac-app`, `mac-design`, `os-integrations`, `build-and-verify`, and `test-mac-app`; they assume a macOS app. Build and test in Xcode 27.1 on the iPhone Duo simulator, and use Apple's "get my app ready for iPhone Duo" skill (`xcrun agent skills export`).

**Starter reference (do not fork this as the product):** https://github.com/artemnovichkov/iPhone-Duo-by-Examples (MIT). Copy patterns from this Duo SwiftUI API catalog into a new iOS 27.1 app.

**Text:** World English Bible Classic, public domain, from eBible. Canonical files: https://eBible.org/Scriptures/eng-web_usfm.zip. License: https://ebible.org/engwebp/copyright.htm. Parse USFM, keep paragraph and poetry structure, and hide chapter and verse markers in the UI. "World English Bible" is a trademark of eBible.org; do not use that name if the wording is changed.

## First step

Install the BAMA skills, write the one-page app brief, and download the WEB USFM package. Scaffold a new SwiftUI iOS 27.1 project, not a Mac app. Render one book as unnumbered paragraphs, with a font-size control only, in vertical-scroll mode on the iPhone Duo simulator.
