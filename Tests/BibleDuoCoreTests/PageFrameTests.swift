import Testing

@testable import BibleDuoCore

private func spread(
  viewWidth: Double,
  viewHeight: Double,
  division: DivisionBox
) -> (PanePair, ViewBox)? {
  guard
    case .spread(let panes) = readerChrome(
      viewWidth: viewWidth, viewHeight: viewHeight, division: division)
  else { return nil }
  return (panes, division.fold)
}

@Test func mirroredMarginsAroundAThinFold() throws {
  let division = DivisionBox(
    frame: ViewBox(x: 380, y: 0, width: 40, height: 400),
    isActive: true,
    margins: BoxInsets(top: 0, leading: 20, bottom: 0, trailing: 20)
  )
  let (panes, fold) = try #require(spread(viewWidth: 800, viewHeight: 400, division: division))
  let frames = spreadFrames(
    panes: panes, fold: fold, viewWidth: 800, viewHeight: 400, safeArea: .zero, occlusions: [],
    fontPoints: 20)
  let outer = PageMetrics.outerMargin
  let gap = frames.second.x - frames.first.maxX
  #expect(frames.first.x == outer)
  #expect(frames.second.maxX == 800 - outer)
  #expect(frames.first.y == PageMetrics.verticalMargin)
  #expect(frames.first.y == frames.second.y)
  #expect(frames.first.height == frames.second.height)
  #expect(frames.first.width == frames.second.width)
  #expect(frames.measure == frames.first.width)
  #expect(abs(gap - PageMetrics.maxCreaseGapMultiple * outer) < 0.01)
  #expect(frames.first.maxX <= fold.x)
  #expect(frames.second.x >= fold.maxX)
  #expect(abs((fold.x - frames.first.maxX) - (frames.second.x - fold.maxX)) < 0.01)
  #expect(abs(frames.firstPage.maxX - frames.secondPage.x) < 0.01)
  let foldCenter = fold.x + fold.width / 2
  #expect(abs(frames.firstPage.maxX - foldCenter) < 0.01)
}

@Test func fatDivisionFrameDoesNotWidenTheGutter() throws {
  let division = DivisionBox(
    frame: ViewBox(x: 440, y: 0, width: 120, height: 400),
    isActive: false,
    margins: BoxInsets(top: 0, leading: 60, bottom: 0, trailing: 60)
  )
  let (panes, fold) = try #require(spread(viewWidth: 1000, viewHeight: 400, division: division))
  let frames = spreadFrames(
    panes: panes, fold: fold, viewWidth: 1000, viewHeight: 400, safeArea: .zero, occlusions: [],
    fontPoints: 20)
  let gap = frames.second.x - frames.first.maxX
  #expect(abs(gap - PageMetrics.maxCreaseGapMultiple * PageMetrics.outerMargin) < 0.01)
  #expect(gap < division.frame.width)
  #expect(frames.first.maxX > division.frame.x)
  #expect(frames.first.maxX <= fold.x)
  #expect(frames.first.height == frames.second.height)
  #expect(frames.first.width == frames.second.width)
}

@Test func measureCapCentersMatchingBlocks() throws {
  let division = DivisionBox(
    frame: ViewBox(x: 980, y: 0, width: 40, height: 400),
    isActive: false,
    margins: BoxInsets(top: 0, leading: 20, bottom: 0, trailing: 20)
  )
  let (panes, fold) = try #require(spread(viewWidth: 2000, viewHeight: 400, division: division))
  let frames = spreadFrames(
    panes: panes, fold: fold, viewWidth: 2000, viewHeight: 400, safeArea: .zero, occlusions: [],
    fontPoints: 20)
  let cap = PageMetrics.measureCap(points: 20)
  #expect(frames.measure == cap)
  #expect(frames.first.width == cap)
  #expect(frames.second.width == cap)
  #expect(frames.first.x == PageMetrics.outerMargin)
  #expect(abs(frames.second.maxX - (2000 - PageMetrics.outerMargin)) < 0.01)
  #expect(frames.first.height == frames.second.height)
  let leftGap = fold.x - frames.first.maxX
  let rightGap = frames.second.x - fold.maxX
  #expect(abs(leftGap - rightGap) < 0.01)
}

@Test func safeAreaKeepsTheOuterEdgeClear() throws {
  let division = DivisionBox(
    frame: ViewBox(x: 380, y: 0, width: 40, height: 400),
    isActive: true
  )
  let (panes, fold) = try #require(spread(viewWidth: 800, viewHeight: 400, division: division))
  let safe = BoxInsets(top: 0, leading: 0, bottom: 0, trailing: 84)
  let frames = spreadFrames(
    panes: panes, fold: fold, viewWidth: 800, viewHeight: 400, safeArea: safe, occlusions: [],
    fontPoints: 20)
  #expect(abs(frames.second.maxX - (800 - 84 - PageMetrics.outerMargin)) < 0.01)
  #expect(abs(frames.first.x - (800 - frames.second.maxX)) < 0.01)
  #expect(abs((frames.first.x - frames.firstPage.x) - PageMetrics.outerMargin) < 0.01)
  #expect(abs((frames.secondPage.maxX - frames.second.maxX) - PageMetrics.outerMargin) < 0.01)
  #expect(frames.first.width == frames.second.width)
  #expect(frames.first.height == frames.second.height)
  #expect(frames.second.x >= division.frame.maxX)
  let foldCenter = division.fold.x + division.fold.width / 2
  #expect(abs(frames.firstPage.maxX - foldCenter) < 0.01)
}

@Test func stackedPagesMirrorAroundTheHorizontalCrease() throws {
  let division = DivisionBox(
    frame: ViewBox(x: 0, y: 380, width: 400, height: 40),
    isActive: true,
    margins: BoxInsets(top: 20, leading: 0, bottom: 20, trailing: 0)
  )
  let (panes, fold) = try #require(spread(viewWidth: 400, viewHeight: 800, division: division))
  let frames = spreadFrames(
    panes: panes, fold: fold, viewWidth: 400, viewHeight: 800, safeArea: .zero, occlusions: [],
    fontPoints: 20)
  let gap = frames.second.y - frames.first.maxY
  #expect(frames.first.x == PageMetrics.portraitSideMargin)
  #expect(frames.first.width == frames.second.width)
  #expect(frames.first.height == frames.second.height)
  #expect(abs(gap - PageMetrics.maxCreaseGapMultiple * PageMetrics.outerMargin) < 0.01)
  #expect(frames.first.maxY <= fold.y)
  #expect(frames.second.y >= fold.maxY)
}

@Test func stackedColumnIsCenteredWhenTheMeasureCaps() throws {
  let division = DivisionBox(
    frame: ViewBox(x: 0, y: 380, width: 2000, height: 40),
    isActive: true,
    margins: BoxInsets(top: 20, leading: 0, bottom: 20, trailing: 0)
  )
  let (panes, fold) = try #require(spread(viewWidth: 2000, viewHeight: 800, division: division))
  let frames = spreadFrames(
    panes: panes, fold: fold, viewWidth: 2000, viewHeight: 800, safeArea: .zero, occlusions: [],
    fontPoints: 20)
  let cap = PageMetrics.measureCap(points: 20)
  #expect(frames.first.width == cap)
  #expect(frames.second.width == cap)
  #expect(frames.first.x == frames.second.x)
  #expect(abs(frames.first.x + frames.first.width / 2 - 1000) < 0.01)
}

@Test func portraitColumnCapsTheMeasure() {
  let side = PageMetrics.portraitSideMargin
  let narrow = columnFrame(
    viewWidth: 400, viewHeight: 800, safeArea: .zero, occlusions: [], fontPoints: 20)
  #expect(narrow.x == side)
  #expect(narrow.width == 400 - 2 * side)
  #expect(narrow.y == PageMetrics.verticalMargin)

  let wide = columnFrame(
    viewWidth: 2000, viewHeight: 800, safeArea: .zero, occlusions: [], fontPoints: 20)
  let cap = PageMetrics.measureCap(points: 20)
  #expect(wide.width == cap)
  #expect(abs(wide.x + wide.width / 2 - 1000) < 0.01)
}
