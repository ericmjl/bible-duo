#!/usr/bin/env python3
"""Confirm the built app contains the text bundle.

Run against a simulator build:

    uv run python tools/check_app_resources.py /path/to/BibleDuo.app

The folder reference is copied as ``bundle/`` inside the .app.
"""

from __future__ import annotations

import sys
from pathlib import Path

REQUIRED = (
    "bundle/catalog.json",
    "bundle/books/RUT.json",
)


def missing_resources(app: Path) -> list[str]:
    """Return bundle paths that are absent from ``app``.

    :param app: A built ``.app`` directory, or a fixture with the same layout.
    :returns: Relative paths that are missing.
    """
    return [relative for relative in REQUIRED if not (app / relative).is_file()]


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if len(args) != 1:
        print("usage: check_app_resources.py BibleDuo.app", file=sys.stderr)
        return 2
    app = Path(args[0])
    missing = missing_resources(app)
    if missing:
        print(f"{app} is missing: {', '.join(missing)}", file=sys.stderr)
        return 1
    print(f"{app} contains catalog.json and books/RUT.json")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
