import Testing

@testable import BibleDuoCore

private func verticalFold(active: Bool) -> DivisionBox {
  DivisionBox(frame: ViewBox(x: 380, y: 0, width: 40, height: 400), isActive: active)
}

private func horizontalFold(active: Bool) -> DivisionBox {
  DivisionBox(frame: ViewBox(x: 0, y: 380, width: 400, height: 40), isActive: active)
}

@Test func fullyOpenPortraitScrolls() {
  let chrome = readerChrome(viewWidth: 400, viewHeight: 800, division: verticalFold(active: false))
  #expect(chrome == .vertical)
}

@Test func missingDivisionScrolls() {
  let chrome = readerChrome(viewWidth: 800, viewHeight: 400, division: nil)
  #expect(chrome == .vertical)
}

@Test func fullyOpenLandscapeSplitsTheInactiveCrease() {
  guard
    case .spread(let panes) = readerChrome(
      viewWidth: 800, viewHeight: 400, division: verticalFold(active: false))
  else {
    Issue.record("expected a spread")
    return
  }
  #expect(panes.axis == .sideBySide)
  #expect(panes.first.maxX <= panes.crease.x + 0.001)
  #expect(panes.second.x >= panes.crease.maxX - 0.001)
  #expect(panes.first.width == 380)
  #expect(panes.second.x == 420)
  #expect(panes.second.width == 380)
}

@Test func partiallyOpenLandscapeUsesTheActiveVerticalCrease() {
  guard
    case .spread(let panes) = readerChrome(
      viewWidth: 800, viewHeight: 400, division: verticalFold(active: true))
  else {
    Issue.record("expected a spread")
    return
  }
  #expect(panes.axis == .sideBySide)
  #expect(panes.first.maxX <= panes.crease.x)
  #expect(panes.second.x >= panes.crease.maxX)
}

@Test func partiallyOpenPortraitStacksAroundTheHorizontalCrease() {
  guard
    case .spread(let panes) = readerChrome(
      viewWidth: 400, viewHeight: 800, division: horizontalFold(active: true))
  else {
    Issue.record("expected a spread")
    return
  }
  #expect(panes.axis == .stacked)
  #expect(panes.first.maxY <= panes.crease.y + 0.001)
  #expect(panes.second.y >= panes.crease.maxY - 0.001)
  #expect(panes.first.height == 380)
  #expect(panes.second.y == 420)
}

@Test func occlusionOnTheTrailingEdgeCropsThePage() {
  let page = ViewBox(x: 420, y: 0, width: 380, height: 400)
  let bar = ViewBox(x: 760, y: 0, width: 40, height: 400)
  let content = contentBox(page: page, occlusions: [bar], margin: 0)
  #expect(content.x == 420)
  #expect(content.maxX == 760)
  #expect(content.width == 340)
}

@Test func topPlacePicksTheLineUnderTheTopEdge() {
  let lines = [
    ViewportLine(blockID: "RUT.0003", fraction: 0, minY: -30, height: 20),
    ViewportLine(blockID: "RUT.0004", fraction: 0.25, minY: -8, height: 20),
    ViewportLine(blockID: "RUT.0005", fraction: 0, minY: 14, height: 20),
  ]
  let place = topPlace(bookID: "RUT", lines: lines)
  #expect(place == ReadingPlace(bookID: "RUT", blockID: "RUT.0004", fraction: 0.25))
}
