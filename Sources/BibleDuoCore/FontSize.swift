public struct FontSize: Equatable, Sendable {
  public static let storageKey = "fontSizePoints"
  public static let minimum = 16
  public static let maximum = 30
  public static let step = 2
  public static let defaultPoints = 20

  public var points: Int

  public init(points: Int) {
    self.points = min(Self.maximum, max(Self.minimum, points))
  }

  public var canShrink: Bool {
    points > Self.minimum
  }

  public var canGrow: Bool {
    points < Self.maximum
  }

  public func smaller() -> FontSize {
    FontSize(points: points - Self.step)
  }

  public func larger() -> FontSize {
    FontSize(points: points + Self.step)
  }
}
