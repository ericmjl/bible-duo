/// The reader's place, shared by every layout.
///
/// Vertical scroll, the cover notebook, and a partially open spread store
/// this same value: a book, a block, and a fraction through that block
/// (0 at the first line, 1 at the end). A pose change rebuilds the layout,
/// then brings this block back. The stored value has no pixel offset.
public struct ReadingPlace: Equatable, Sendable, Codable {
  public var bookID: String
  public var blockID: String
  public var fraction: Double

  public init(bookID: String, blockID: String, fraction: Double) {
    self.bookID = bookID
    self.blockID = blockID
    self.fraction = Self.clamp(fraction)
  }

  public static func opening(of book: Book) -> ReadingPlace {
    ReadingPlace(
      bookID: book.id,
      blockID: book.blocks.first?.id ?? book.id,
      fraction: 0
    )
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let bookID = try container.decode(String.self, forKey: .bookID)
    let blockID = try container.decode(String.self, forKey: .blockID)
    let fraction = try container.decode(Double.self, forKey: .fraction)
    self.init(bookID: bookID, blockID: blockID, fraction: fraction)
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(bookID, forKey: .bookID)
    try container.encode(blockID, forKey: .blockID)
    try container.encode(fraction, forKey: .fraction)
  }

  private static func clamp(_ fraction: Double) -> Double {
    guard fraction.isFinite else { return 0 }
    return min(1, max(0, fraction))
  }

  private enum CodingKeys: String, CodingKey {
    case bookID
    case blockID
    case fraction
  }
}
