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
public struct DivisionBox: Equatable, Sendable {
  public var frame: ViewBox
  public var isActive: Bool

  public var isVertical: Bool { frame.height > frame.width }

  public init(frame: ViewBox, isActive: Bool) {
    self.frame = frame
    self.isActive = isActive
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
