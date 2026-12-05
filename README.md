# Bible Duo

A minimal SwiftUI app for iPhone Duo (iOS 27.1) for reading the Bible, not studying it. Text: World English Bible Classic (public domain) from eBible.org.

Planning docs are in `docs/`. The text pipeline is `tools/parse_usfm.py` (run with `uv run`).

The iPhone app is `project.yml` plus the `BibleDuoCore` package. On a Mac with Xcode 27.1:

```bash
brew install xcodegen
xcodegen generate
open BibleDuo.xcodeproj
```

Linux checks: `uv run pytest` and `swift test`.
