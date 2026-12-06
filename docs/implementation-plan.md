# Implementation plan

S-001 only. One story per commit. The app is a SwiftUI iPhone target on iOS 27.1.

## Project format

`BibleDuoCore` is a Swift package at the repo root. `project.yml` (XcodeGen) describes a thin iOS app target that links that package.

The package is Foundation only, so `swift test` runs on Linux. Page breaks, pane frames, and place mapping live in `BibleDuoCore`. The app reads reserved regions and measures the serif with Core Text. `project.yml` is the project file we review. The generated `BibleDuo.xcodeproj` stays untracked.

```text
Package.swift
project.yml
Sources/BibleDuoCore/
App/
Tests/BibleDuoCoreTests/
test/
text/bundle/
tools/parse_usfm.py
```

On a Mac with Xcode 27.1:

```bash
brew install xcodegen
xcodegen generate
open BibleDuo.xcodeproj
```

Open the `.xcodeproj`, so Xcode builds the iPhone app. The package alone is the library and its tests.

## Text bundle

Commit the generated JSON. That is the offline text. The app reads files copied into the bundle.

`text/eng-web_usfm.zip` and `text/usfm/` stay gitignored. The zip stores `*.usfm` at its root. Regenerate with `uv run` (this leaves system site-packages untouched):

```bash
curl -L -o text/eng-web_usfm.zip https://eBible.org/Scriptures/eng-web_usfm.zip
mkdir -p text/usfm
unzip -o text/eng-web_usfm.zip "*.usfm" -d text/usfm
uv run python tools/parse_usfm.py \
  --input-dir text/usfm \
  --output-dir text/bundle
```

The app target copies the whole `text/bundle` folder (a folder reference: `buildPhase: resources`, `type: folder`). XcodeGen 2.45 does not emit a resources phase from a target-level `resources:` list. The folder keeps `catalog.json` and `books/` on their relative paths, so later books are already in the app. The reader still opens Ruth. It finds the book through the catalog. Commit the other books' JSON before S-003, with the command above and no `--only`. The reader then lists `old-testament` and `new-testament`. Deuterocanon files may be committed and stay off that list until you ask. Preface (`FRT`) and Glossary (`GLO`) stay out of the reader.

After a simulator build:

```bash
uv run python tools/check_app_resources.py /path/to/BibleDuo.app
```

## Data model

Value types in `BibleDuoCore`. The book is immutable. Font size and place return a new value when they change.

`Book`: `id`, `name`, `title`, `blocks`.

`Block`: `id`, `kind` (`heading`, `paragraph`, `poetry`, `speaker`, `list`), `text` or poetry `lines` (`indent`, `text`), optional heading `level`, and `ref` (`chapter`, `verse`). `visibleText` is the strings a view may show. `ref` stays on the block for a later anchor. No view reads it.

`PoetryIndent.leading(indent:)` is `indent * 16` points, with negatives clamped to 0. Levels 1, 2, and 3 stay distinct.

## Reading place

`ReadingPlace` is `bookID`, `blockID`, and `fraction` (0 at the first line of the block, 1 at the end). Non-finite fractions become 0. Values outside 0...1 clamp. Codable keys are those three names, so a stored place is a block anchor.

The same value feeds every layout. The reader holds it in memory. A pose change rebuilds the pages, then:

- Vertical scroll: bring the line at that fraction near the top.
- Spread: open the spread that contains that line. Turning a spread stores the first line of the new opening.

Pixel offsets stay out of the model. S-002 stores one JSON `ReadingPlace` in `UserDefaults`. Font size already persists in S-001. A portrait view with no division is the cover notebook, one page at a time. Landscape with no division keeps the vertical scroll.

## Screen

System serif. Headings scale with level (1 largest, 3 italic). Poetry wraps each source line on its own and keeps the indent. Speaker lines are italic. List lines take a small extra indent. Paragraphs are body text. Text is selectable. Pages break on spaces, at line and paragraph boundaries, measured at the current font size. A paragraph may continue onto the next page. The opening page drops the title down and leaves space under it.

Distances live in `PageMetrics`. At the default 20 pt they are: outer and inner margin 36, top and bottom 32, portrait side margin 28, measure cap 34 em, crease gap at most twice the outer margin. They scale with the font size. The app reads the safe area once (the geometry is full-bleed) and crops occlusions, then applies those margins. The division's own `margins` mark the fold inside the reserved frame, so a wide frame does not become a wide gutter.

The only control is **Smaller** and **Larger**, hidden until a tap, then faded. Range 16...30, step 2, default 20. The button at either end disables. The size is `@AppStorage("fontSizePoints")` and survives a relaunch. There is no settings screen, search field, or book list, and no permanent bar.

Pose comes from the view size and the division region. See `docs/ux-design.md`. Fully open portrait is the vertical scroll. Landscape, including tablet mode, is a side-by-side spread when the division is present. Partially open portrait with a horizontal crease stacks the two pages. A portrait view with no division pages as a notebook. Landscape with no division scrolls.

## Files

| File | Role |
| --- | --- |
| `Package.swift` | Swift 6 library and tests |
| `project.yml` | iOS 27.1 app, iPhone family, links the package, folder-references `text/bundle` |
| `Sources/BibleDuoCore/Book.swift` | Book, block, ref, `visibleText` |
| `Sources/BibleDuoCore/FontSize.swift` | Bounds, step, storage key |
| `Sources/BibleDuoCore/ReadingPlace.swift` | Shared place |
| `Sources/BibleDuoCore/PoetryIndent.swift` | Indent in points |
| `Sources/BibleDuoCore/PageMetrics.swift` | Margins, measure cap, title spacing |
| `Sources/BibleDuoCore/Layout.swift` | Panes, mirrored page frames, column, top-of-scroll place |
| `Sources/BibleDuoCore/Pagination.swift` | Word wrap, page pack, baseline grid, place mapping |
| `Sources/BibleDuoCore/PageCatalog.swift` | Next and previous page, and spread, indices |
| `App/BibleDuoApp.swift` | `@main`, loads Ruth, or shows "Unable to open Ruth." |
| `App/BundledBook.swift` | Catalog, then `books/RUT.json` beside it |
| `App/ReadingView.swift` | Place, font size, previews |
| `App/ReaderScreen.swift` | Chooses scroll or spread from this layout pass |
| `App/DuoGeometry.swift` | Reserved regions, including an inactive division |
| `App/SerifMeasure.swift` | Core Text width and line height |
| `App/VerticalReader.swift` | Portrait scroll, tap to show the font controls |
| `App/SpreadReader.swift` | Spread or cover pages, and the font controls |
| `App/PageTurner.swift` | Page curl, or a slide when the curl does not fit |
| `App/LineText.swift` | One laid line |
| `App/FontSizeControls.swift` | Smaller and Larger, no divider |
| `Tests/BibleDuoCoreTests/` | Swift Testing, no test classes |
| `test/test_parse_usfm.py` | Parser fixture and the committed JSON |
| `test/test_reader_surface.py` | App sources and `project.yml` |
| `pyproject.toml` | `uv run pytest` |

The app target sets `SWIFT_DEFAULT_ACTOR_ISOLATION` to `MainActor`. The library does not, so the value types stay usable from tests.

## APIs

Ordinary SwiftUI: `ScrollView`, `LazyVStack`, `Text`, `Button`, `AppStorage`, `Font.system(design: .serif)`, `textSelection`, `GeometryReader`, `safeAreaInsets`. The geometry ignores the safe area and the page math applies those insets once, then the book margins. `safeAreaInset` covered the last line on iOS 27.2, so there is no permanent bar. Fully open portrait is that scroll view, with continuous scrolling. Side-by-side spreads and the cover notebook use `UIPageViewController` page curl. A horizontal crease uses the scroll transition, because a page curl has no horizontal spine. Reduce Motion uses the scroll transition everywhere.

Layout reads, on every pass:

- `proxy.reservedRegions(kind: .division, options: .includeInactive)`
- `proxy.reservedRegions(kind: .occlusion)`

`ReservedRegion.frame` and `isActive` decide the panes. The hinge angle is not an input. `onHingeChange` and `DeviceHinge` stay unused. `CameraCaptureAccessory` and `sceneAccessory` stay out.

Flagged and unused: the 0° / 180° reading of `DeviceHinge.angle` is [U] in `docs/research.md`. Reserved-region timing after the first layout pass is [U]. The exact fold width is [U]; the reader uses the frame the system returns and does not hardcode a gap. If a fully open landscape simulator returns no division at all, the reader falls back to the vertical scroll.

## Commits

1. **Document the S-001 build plan and the text bundle decision.** `docs/implementation-plan.md` and the decision in `docs/text-pipeline.md`.

2. **Read Ruth as unnumbered paragraphs with a font-size control.** The files above, plus `README.md`, `.gitignore`, and the S-001 note in `docs/user-stories.md`. Status stays `doing` until the simulator checks pass.

The inner-display spread (side by side, and stacked when the crease is horizontal) is in this build, including fully open landscape. The cover notebook is in this build for a portrait view with no division. Still later, one story per commit: S-002 stores `ReadingPlace`. S-003 adds the book list and the 66-book bundle. S-006 is the cover half of place-keeping; the inner poses already keep the in-session place.

## Checks on Linux

```bash
uv run pytest
swift test
swift-format lint --recursive --strict Package.swift Sources Tests App
```

`uv run pytest` covers the parser, the committed Ruth and Psalms JSON, the `project.yml` folder reference, and a fixture `.app` that must contain `bundle/catalog.json` and `bundle/books/RUT.json`. `swift test` covers decode, font size, indent, `ReadingPlace`, the four pose mappings, word wrap, page breaks, the baseline grid, spread indices, and spread-to-place mapping. The surface test requires the two `reservedRegions` calls and rejects hinge-angle layout and study controls.

GitHub Actions, on `xcode-27` with Xcode 27.2 selected, runs `xcodegen generate` and `xcodebuild` for the iOS Simulator. That is the check that catches an iOS compile error Linux cannot see.

## Checks on your Mac

Xcode 27.2, scheme BibleDuo, iPhone Duo simulator, iOS 27.2. Regenerate with `xcodegen generate` before you run.

- Fully open, portrait: Ruth scrolls vertically, and a flick keeps going. "The Book of" and "Ruth" start below the status bar, with space before the first paragraph. No bar is on screen until you tap. The side margins are comfortable, and a wide window does not stretch the line past a readable measure.
- The screen shows no chapter number, verse number, footnote, or study control.
- A tap shows Smaller and Larger. They fade. The text reflows. Force-quit and relaunch: the size remains. At 16 and at 30, the matching button is disabled.
- Fully open landscape: two pages with matching top and bottom, a gutter about twice the outer margin, and the same outer margin from each usable edge, including beside the status bar. The last lines of the two pages sit on the same baseline. A page curl turns the spread. Nothing sits on the crease. Smaller is at the bottom of the left page and Larger at the bottom of the right, and only after a tap in the middle.
- Partially open landscape: the same side-by-side curl around the active crease.
- Partially open portrait: one page on the top half, the next on the bottom, the column centered, crease band empty. A vertical slide moves one spread.
- Turn a spread, then rotate back to fully open portrait: the same block is near the top of the scroll.
- Closed, portrait: one notebook page, inside the safe area, with side margins. A curl turns one page. With Reduce Motion on, the curl is a slide.
- If the app says "Unable to open Ruth.", run `uv run python tools/check_app_resources.py` on the built `.app`. It should contain `bundle/catalog.json` and `bundle/books/RUT.json`.
- The Poetry preview in `ReadingView.swift` shows indent levels 1 and 2 on separate lines. The installed app itself shows Ruth.
- The running app has one scene. It does not register a camera capture accessory.
- If fully open landscape stays one column, the simulator returned no division. The reader does not invent a crease.
