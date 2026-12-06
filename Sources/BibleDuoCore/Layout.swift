import Foundation

public struct ViewBox: Equatable, Sendable {
  public var x: Double
  public var y: Double
  public var width: Double
  public var height: Double

  public var maxX: Double { x + width }
  public var maxY: Double { y + height }

  public init(x: Double, y: Double, width: Double, height: Double) {
    self.x = x
    self.y = y
    self.width = width
    self.height = height
  }

  public func inset(by margin: Double) -> ViewBox {
    let dx = min(margin, width / 2)
    let dy = min(margin, height / 2)
    return ViewBox(
      x: x + dx,
      y: y + dy,
      width: max(0, width - 2 * dx),
      height: max(0, height - 2 * dy)
    )
  }
}

/// A fold from `GeometryProxy.reservedRegions(kind: .division)`.
/// `isActive` is the region's own flag: the fold is inactive when the device is fully open.
public struct BoxInsets: Equatable, Sendable {
  public var top: Double
  public var leading: Double
  public var bottom: Double
  public var trailing: Double

  public static let zero = BoxInsets(top: 0, leading: 0, bottom: 0, trailing: 0)

  public init(top: Double, leading: Double, bottom: Double, trailing: Double) {
    self.top = top
    self.leading = leading
    self.bottom = bottom
    self.trailing = trailing
  }
}

public struct DivisionBox: Equatable, Sendable {
  public var frame: ViewBox
  public var isActive: Bool
  /// Insets from `frame` to the fold itself. The frame includes these margins.
  public var margins: BoxInsets

  public var isVertical: Bool { frame.height > frame.width }

  /// The fold line inside `frame`, after the region's own margins.
  public var fold: ViewBox {
    ViewBox(
      x: frame.x + margins.leading,
      y: frame.y + margins.top,
      width: max(0, frame.width - margins.leading - margins.trailing),
      height: max(0, frame.height - margins.top - margins.bottom)
    )
  }

  public init(frame: ViewBox, isActive: Bool, margins: BoxInsets = .zero) {
    self.frame = frame
    self.isActive = isActive
    self.margins = margins
  }
}

public enum SpreadAxis: Equatable, Sendable {
  case sideBySide
  case stacked
}

public struct PanePair: Equatable, Sendable {
  public var axis: SpreadAxis
  public var first: ViewBox
  public var second: ViewBox
  public var crease: ViewBox

  public init(axis: SpreadAxis, first: ViewBox, second: ViewBox, crease: ViewBox) {
    self.axis = axis
    self.first = first
    self.second = second
    self.crease = crease
  }
}

public enum ReaderChrome: Equatable, Sendable {
  case vertical
  case spread(PanePair)
}

/// Pose from the view's size and the division region. The hinge angle is not an input.
///
/// Fully open portrait is a tall view whose division is missing or inactive: one vertical scroll.
/// Fully open landscape keeps the inactive vertical division and pages on either side of it.
/// An active division follows the crease: vertical crease is side by side, horizontal crease is stacked.
public func readerChrome(viewWidth: Double, viewHeight: Double, division: DivisionBox?)
  -> ReaderChrome
{
  guard let division else { return .vertical }
  let portrait = viewHeight >= viewWidth
  if portrait && !division.isActive {
    return .vertical
  }
  if division.isVertical {
    let rightX = division.frame.maxX
    return .spread(
      PanePair(
        axis: .sideBySide,
        first: ViewBox(x: 0, y: 0, width: max(0, division.frame.x), height: viewHeight),
        second: ViewBox(x: rightX, y: 0, width: max(0, viewWidth - rightX), height: viewHeight),
        crease: division.frame
      )
    )
  }
  let bottomY = division.frame.maxY
  return .spread(
    PanePair(
      axis: .stacked,
      first: ViewBox(x: 0, y: 0, width: viewWidth, height: max(0, division.frame.y)),
      second: ViewBox(x: 0, y: bottomY, width: viewWidth, height: max(0, viewHeight - bottomY)),
      crease: division.frame
    )
  )
}

/// Shrinks a pane so its text misses the margin and any occlusion that touches an edge.
public func contentBox(page: ViewBox, occlusions: [ViewBox], margin: Double) -> ViewBox {
  var box = page.inset(by: margin)
  for occlusion in occlusions {
    let overlapX = min(box.maxX, occlusion.maxX) - max(box.x, occlusion.x)
    let overlapY = min(box.maxY, occlusion.maxY) - max(box.y, occlusion.y)
    guard overlapX > 0.5, overlapY > 0.5 else { continue }
    let touchesRight = occlusion.maxX >= box.maxX - 0.5 && occlusion.x > box.x
    let touchesLeft = occlusion.x <= box.x + 0.5 && occlusion.maxX < box.maxX
    let touchesTop = occlusion.y <= box.y + 0.5 && occlusion.maxY < box.maxY
    let touchesBottom = occlusion.maxY >= box.maxY - 0.5 && occlusion.y > box.y
    if touchesRight {
      box.width = max(0, occlusion.x - box.x)
    } else if touchesLeft {
      let newX = occlusion.maxX
      box.width = max(0, box.maxX - newX)
      box.x = newX
    } else if touchesTop {
      let newY = occlusion.maxY
      box.height = max(0, box.maxY - newY)
      box.y = newY
    } else if touchesBottom {
      box.height = max(0, occlusion.y - box.y)
    }
  }
  return box
}

public struct ViewportLine: Equatable, Sendable {
  public var blockID: String
  public var fraction: Double
  public var minY: Double
  public var height: Double

  public init(blockID: String, fraction: Double, minY: Double, height: Double) {
    self.blockID = blockID
    self.fraction = fraction
    self.minY = minY
    self.height = height
  }
}

public struct SpreadFrames: Equatable, Sendable {
  public var first: ViewBox
  public var second: ViewBox
  public var measure: Double

  public init(first: ViewBox, second: ViewBox, measure: Double) {
    self.first = first
    self.second = second
    self.measure = measure
  }
}

/// Text blocks for the two panes. Margins mirror, both blocks share a height, and the measure is capped.
public func spreadFrames(
  panes: PanePair,
  fold: ViewBox,
  viewWidth: Double,
  viewHeight: Double,
  safeArea: BoxInsets,
  occlusions: [ViewBox],
  fontPoints: Double
) -> SpreadFrames {
  let outer = PageMetrics.at(PageMetrics.outerMargin, points: fontPoints)
  let inner = PageMetrics.at(PageMetrics.innerMargin, points: fontPoints)
  let vertical = PageMetrics.at(PageMetrics.verticalMargin, points: fontPoints)
  let side = PageMetrics.at(PageMetrics.portraitSideMargin, points: fontPoints)
  let firstPane = screenSafePane(
    panes.first, viewWidth: viewWidth, viewHeight: viewHeight, safeArea: safeArea,
    occlusions: occlusions)
  let secondPane = screenSafePane(
    panes.second, viewWidth: viewWidth, viewHeight: viewHeight, safeArea: safeArea,
    occlusions: occlusions)
  switch panes.axis {
  case .sideBySide:
    return sideBySideFrames(
      firstPane: firstPane, secondPane: secondPane, fold: fold, outer: outer, inner: inner,
      vertical: vertical, fontPoints: fontPoints)
  case .stacked:
    return stackedFrames(
      firstPane: firstPane, secondPane: secondPane, fold: fold, outer: outer, inner: inner,
      side: side, fontPoints: fontPoints)
  }
}

/// The portrait column: side margins, then a centered measure cap.
public func columnFrame(
  viewWidth: Double,
  viewHeight: Double,
  safeArea: BoxInsets,
  occlusions: [ViewBox],
  fontPoints: Double
) -> ViewBox {
  let usable = screenSafePane(
    ViewBox(x: 0, y: 0, width: viewWidth, height: viewHeight),
    viewWidth: viewWidth,
    viewHeight: viewHeight,
    safeArea: safeArea,
    occlusions: occlusions
  )
  let side = PageMetrics.at(PageMetrics.portraitSideMargin, points: fontPoints)
  let vertical = PageMetrics.at(PageMetrics.verticalMargin, points: fontPoints)
  var x = usable.x + min(side, usable.width / 3)
  var width = max(1, usable.width - (x - usable.x) - min(side, usable.width / 3))
  let cap = PageMetrics.measureCap(points: fontPoints)
  if width > cap {
    x += (width - cap) / 2
    width = cap
  }
  let y = usable.y + min(vertical, usable.height / 3)
  let height = max(1, usable.height - (y - usable.y) - min(vertical, usable.maxY - y))
  return ViewBox(x: x, y: y, width: width, height: height)
}

private func sideBySideFrames(
  firstPane: ViewBox,
  secondPane: ViewBox,
  fold: ViewBox,
  outer: Double,
  inner: Double,
  vertical: Double,
  fontPoints: Double
) -> SpreadFrames {
  let top = max(firstPane.y, secondPane.y) + vertical
  let bottom = min(firstPane.maxY, secondPane.maxY) - vertical
  let height = max(1, bottom - top)
  var first = horizontalBlock(
    usable: firstPane, y: top, height: height, leading: outer, trailing: inner)
  var second = horizontalBlock(
    usable: secondPane, y: top, height: height, leading: inner, trailing: outer)
  let maxGap = PageMetrics.maxCreaseGapMultiple * outer
  let gap = second.x - first.maxX
  if gap > maxGap {
    let pull = (gap - maxGap) / 2
    let firstPull = min(pull, max(0, fold.x - first.maxX))
    let secondPull = min(pull, max(0, second.x - fold.maxX))
    first.width += firstPull
    second.x -= secondPull
    second.width += secondPull
  }
  let measure = min(first.width, second.width, PageMetrics.measureCap(points: fontPoints))
  return SpreadFrames(
    first: centerWidth(first, measure: measure),
    second: centerWidth(second, measure: measure),
    measure: measure
  )
}

private func stackedFrames(
  firstPane: ViewBox,
  secondPane: ViewBox,
  fold: ViewBox,
  outer: Double,
  inner: Double,
  side: Double,
  fontPoints: Double
) -> SpreadFrames {
  let left = max(firstPane.x, secondPane.x) + side
  let right = min(firstPane.maxX, secondPane.maxX) - side
  var width = max(1, right - left)
  var x = left
  let cap = PageMetrics.measureCap(points: fontPoints)
  if width > cap {
    x += (width - cap) / 2
    width = cap
  }
  var first = ViewBox(
    x: x,
    y: firstPane.y + outer,
    width: width,
    height: max(1, firstPane.height - outer - inner)
  )
  var second = ViewBox(
    x: x,
    y: secondPane.y + inner,
    width: width,
    height: max(1, secondPane.height - outer - inner)
  )
  let matched = min(first.height, second.height)
  if first.height > matched {
    first.y += first.height - matched
    first.height = matched
  }
  if second.height > matched {
    second.height = matched
  }
  let maxGap = PageMetrics.maxCreaseGapMultiple * outer
  let gap = second.y - first.maxY
  if gap > maxGap {
    let pull = (gap - maxGap) / 2
    let firstPull = min(pull, max(0, fold.y - first.maxY))
    let secondPull = min(pull, max(0, second.y - fold.maxY))
    first.height += firstPull
    second.y -= secondPull
    second.height += secondPull
  }
  let height = min(first.height, second.height)
  if first.height > height {
    first.y += first.height - height
    first.height = height
  }
  second.height = height
  return SpreadFrames(first: first, second: second, measure: width)
}

private func horizontalBlock(
  usable: ViewBox, y: Double, height: Double, leading: Double, trailing: Double
) -> ViewBox {
  let lead = min(leading, max(0, usable.width / 3))
  let trail = min(trailing, max(0, (usable.width - lead) / 2))
  return ViewBox(
    x: usable.x + lead, y: y, width: max(1, usable.width - lead - trail), height: height)
}

private func centerWidth(_ block: ViewBox, measure: Double) -> ViewBox {
  guard block.width > measure else { return block }
  return ViewBox(
    x: block.x + (block.width - measure) / 2,
    y: block.y,
    width: measure,
    height: block.height
  )
}

private func screenSafePane(
  _ pane: ViewBox,
  viewWidth: Double,
  viewHeight: Double,
  safeArea: BoxInsets,
  occlusions: [ViewBox]
) -> ViewBox {
  var box = pane
  if pane.x <= 0.5 {
    let cut = min(max(0, safeArea.leading), box.width)
    box.x += cut
    box.width -= cut
  }
  if pane.maxX >= viewWidth - 0.5 {
    box.width = max(0, box.width - max(0, safeArea.trailing))
  }
  if pane.y <= 0.5 {
    let cut = min(max(0, safeArea.top), box.height)
    box.y += cut
    box.height -= cut
  }
  if pane.maxY >= viewHeight - 0.5 {
    box.height = max(0, box.height - max(0, safeArea.bottom))
  }
  return contentBox(page: box, occlusions: occlusions, margin: 0)
}

/// The line that occupies the top of a vertical scroll.
public func topPlace(bookID: String, lines: [ViewportLine]) -> ReadingPlace? {
  let covering = lines.filter { $0.minY <= 1 && $0.minY + $0.height > 1 }
  if let chosen = covering.max(by: { $0.minY < $1.minY }) {
    return ReadingPlace(bookID: bookID, blockID: chosen.blockID, fraction: chosen.fraction)
  }
  if let below = lines.filter({ $0.minY >= 0 }).min(by: { $0.minY < $1.minY }) {
    return ReadingPlace(bookID: bookID, blockID: below.blockID, fraction: below.fraction)
  }
  return nil
}
