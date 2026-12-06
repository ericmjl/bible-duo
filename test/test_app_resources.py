"""The app bundle must include the text folder, not a loose RUT.json lookup."""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path
from types import ModuleType

ROOT = Path(__file__).resolve().parents[1]


def load_checker() -> ModuleType:
    """Load the .app resource checker.

    :returns: The checker module.
    """
    path = ROOT / "tools" / "check_app_resources.py"
    spec = importlib.util.spec_from_file_location("check_app_resources", path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"unable to load {path}")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


CHECKER = load_checker()


def test_project_copies_the_text_folder() -> None:
    """XcodeGen lists text/bundle as a folder resource, which emits a resources phase."""
    yml = (ROOT / "project.yml").read_text(encoding="utf-8")
    assert "path: text/bundle" in yml
    assert "buildPhase: resources" in yml
    assert "type: folder" in yml
    assert "text/bundle/books/RUT.json" not in yml


def test_checker_accepts_a_folder_reference_layout(tmp_path: Path) -> None:
    """A built app keeps catalog.json and Ruth beside each other under bundle/."""
    app = tmp_path / "BibleDuo.app"
    books = app / "bundle" / "books"
    books.mkdir(parents=True)
    (app / "bundle" / "catalog.json").write_text("{}\n", encoding="utf-8")
    (books / "RUT.json").write_text("{}\n", encoding="utf-8")
    assert CHECKER.missing_resources(app) == []


def test_checker_reports_a_missing_book(tmp_path: Path) -> None:
    """Catalog alone is not enough; Ruth has to be in the app too."""
    app = tmp_path / "BibleDuo.app"
    (app / "bundle").mkdir(parents=True)
    (app / "bundle" / "catalog.json").write_text("{}\n", encoding="utf-8")
    assert CHECKER.missing_resources(app) == ["bundle/books/RUT.json"]
