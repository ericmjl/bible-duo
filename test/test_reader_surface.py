"""Guards on the iPhone app sources for S-001."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

FORBIDDEN = (
    ".ref",
    "UIScreen",
    "UIDevice",
    "DeviceHinge",
    "onHingeChange",
    "sceneAccessory",
    "CameraCaptureAccessory",
    "userInterfaceIdiom",
    "TextField",
    ".searchable",
)


def app_sources() -> str:
    """Read every Swift file under ``App``.

    :returns: The files joined with newlines.
    """
    paths = sorted((ROOT / "App").glob("*.swift"))
    assert paths, "App sources are missing"
    return "\n".join(path.read_text(encoding="utf-8") for path in paths)


def test_app_sources_leave_out_study_chrome() -> None:
    """The reading screen has font-size buttons and no study apparatus."""
    sources = app_sources()
    for token in FORBIDDEN:
        assert token not in sources, token
    assert 'Text("Chapter' not in sources
    assert 'Text("Verse' not in sources
    assert 'Button("Smaller"' in sources
    assert 'Button("Larger"' in sources
    assert "FontSize.storageKey" in sources
    assert "reservedRegions(kind: .division, options: .includeInactive)" in sources
    assert "reservedRegions(kind: .occlusion)" in sources


def test_core_stays_free_of_swiftui() -> None:
    """The shared model builds without SwiftUI so Linux can test it."""
    files = sorted((ROOT / "Sources" / "BibleDuoCore").glob("*.swift"))
    assert files
    for path in files:
        text = path.read_text(encoding="utf-8")
        assert "SwiftUI" not in text
        assert "UIKit" not in text


def test_project_is_an_iphone_app() -> None:
    """XcodeGen describes an iOS 27.1 iPhone app."""
    yml = (ROOT / "project.yml").read_text(encoding="utf-8")
    assert "platform: iOS" in yml
    assert 'iOS: "27.1"' in yml
    assert "macOS" not in yml
    assert 'SUPPORTS_MACCATALYST: "NO"' in yml
    assert 'TARGETED_DEVICE_FAMILY: "1"' in yml
    assert "path: text/bundle" in yml
    assert "buildPhase: resources" in yml
    assert "type: folder" in yml
