import Foundation

public protocol LineMeasuring {
  func width(of text: String, scale: Double) -> Double
  func lineHeight(scale: Double) -> Double
}

public struct FixedAdvanceMeasure: LineMeasuring, Sendable {
  public var advance: Double
  public var lineHeight: Double

  public init(advance: Double, lineHeight: Double) {
    self.advance = advance
    self.lineHeight = lineHeight
  }

  public func width(of text: String, scale: Double) -> Double {
    Double(text.count) * advance * scale
  }

  public func lineHeight(scale: Double) -> Double {
    lineHeight * scale
  }
}

public struct LaidLine: Equatable, Sendable {
  public var id: String
  public var blockID: String
  public var fraction: Double
  public var text: String
  public var indent: Double
  public var height: Double
  public var gapBefore: Double
  public var scale: Double
  public var italic: Bool
  public var isHeading: Bool

  public init(
    id: String,
    blockID: String,
    fraction: Double,
    text: String,
    indent: Double,
    height: Double,
    gapBefore: Double,
    scale: Double,
    italic: Bool,
    isHeading: Bool
  ) {
    self.id = id
    self.blockID = blockID
    self.fraction = fraction
    self.text = text
    self.indent = indent
    self.height = height
    self.gapBefore = gapBefore
    self.scale = scale
    self.italic = italic
    self.isHeading = isHeading
  }
}

public struct ReaderPage: Equatable, Sendable {
  public var index: Int
  public var lines: [LaidLine]

  public init(index: Int, lines: [LaidLine]) {
    self.index = index
    self.lines = lines
  }
}

public struct SpreadWindow: Equatable, Sendable {
  public var index: Int
  public var first: ReaderPage
  public var second: ReaderPage?

  public init(index: Int, first: ReaderPage, second: ReaderPage?) {
    self.index = index
    self.first = first
    self.second = second
  }
}

public enum LineLayout {
  public static func lay(
    book: Book,
    width: Double,
    measure: any LineMeasuring,
    points: Double = Double(FontSize.defaultPoints)
  ) -> [LaidLine] {
    let scale = points / Double(FontSize.defaultPoints)
    var laid: [LaidLine] = []
    var bodyStarted = false
    for block in book.blocks {
      let pieces = pieces(for: block, width: width, measure: measure)
      let heading = block.kind == .heading
      let count = pieces.count
      for (index, piece) in pieces.enumerated() {
        let gap: Double
        if laid.isEmpty {
          gap = 0
        } else if index > 0 {
          gap = PageMetrics.lineGap * scale
        } else if heading {
          gap = PageMetrics.headingGap * scale
        } else if !bodyStarted {
          gap = PageMetrics.titleGap * scale
        } else {
          gap = PageMetrics.paragraphGap * scale
        }
        let fraction = count <= 1 ? 0 : Double(index) / Double(count - 1)
        laid.append(
          LaidLine(
            id: "\(block.id)#\(index)",
            blockID: block.id,
            fraction: fraction,
            text: piece.text,
            indent: piece.indent,
            height: piece.height,
            gapBefore: gap,
            scale: piece.scale,
            italic: piece.italic,
            isHeading: piece.isHeading
          )
        )
      }
      if !heading {
        bodyStarted = true
      }
    }
    return laid
  }

  private struct Piece {
    var text: String
    var indent: Double
    var height: Double
    var scale: Double
    var italic: Bool
    var isHeading: Bool
  }

  private static func pieces(for block: Block, width: Double, measure: any LineMeasuring) -> [Piece]
  {
    switch block.kind {
    case .poetry:
      return (block.lines ?? []).flatMap { line in
        let indent = PoetryIndent.leading(indent: line.indent)
        return wrap(line.text, width: max(24, width - indent), scale: 1, measure: measure).map {
          text in
          Piece(
            text: text,
            indent: indent,
            height: measure.lineHeight(scale: 1),
            scale: 1,
            italic: false,
            isHeading: false
          )
        }
      }
    case .heading:
      let scale = headingScale(level: block.level)
      return wrap(block.text ?? "", width: width, scale: scale, measure: measure).map { text in
        Piece(
          text: text,
          indent: 0,
          height: measure.lineHeight(scale: scale),
          scale: scale,
          italic: block.level == 3,
          isHeading: true
        )
      }
    case .speaker:
      return wrap(block.text ?? "", width: width, scale: 1, measure: measure).map { text in
        Piece(
          text: text, indent: 0, height: measure.lineHeight(scale: 1), scale: 1, italic: true,
          isHeading: false)
      }
    case .list:
      let indent = 12.0
      return wrap(block.text ?? "", width: max(24, width - indent), scale: 1, measure: measure).map
      { text in
        Piece(
          text: text, indent: indent, height: measure.lineHeight(scale: 1), scale: 1, italic: false,
          isHeading: false)
      }
    case .paragraph:
      return wrap(block.text ?? "", width: width, scale: 1, measure: measure).map { text in
        Piece(
          text: text, indent: 0, height: measure.lineHeight(scale: 1), scale: 1, italic: false,
          isHeading: false)
      }
    }
  }

  /// Breaks on spaces. A word wider than the line stays whole on its own line.
  public static func wrap(_ text: String, width: Double, scale: Double, measure: any LineMeasuring)
    -> [String]
  {
    let words = text.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
    guard !words.isEmpty else { return [] }
    var lines: [String] = []
    var current = ""
    for word in words {
      let candidate = current.isEmpty ? word : current + " " + word
      if current.isEmpty || measure.width(of: candidate, scale: scale) <= width {
        current = candidate
      } else {
        lines.append(current)
        current = word
      }
    }
    if !current.isEmpty {
      lines.append(current)
    }
    return lines
  }

  public static func headingScale(level: Int?) -> Double {
    switch level {
    case 1:
      1.45
    case 3:
      1
    default:
      1.15
    }
  }
}

public enum PagePlanner {
  /// Packs whole lines so a page fills its block. `openingDrop` applies only to the first page.
  /// A paragraph may continue onto the next page. Only the last page may come up short.
  public static func paginate(
    _ lines: [LaidLine],
    pageHeight: Double,
    openingDrop: Double = 0
  ) -> [ReaderPage] {
    var pages: [ReaderPage] = []
    var current: [LaidLine] = []
    var used = 0.0
    func flush() {
      guard !current.isEmpty else { return }
      pages.append(ReaderPage(index: pages.count, lines: current))
      current = []
      used = 0
    }
    for line in lines {
      let opening = pages.isEmpty && current.isEmpty ? openingDrop : 0
      let gap = current.isEmpty ? opening : line.gapBefore
      if !current.isEmpty && used + gap + line.height > pageHeight {
        flush()
      }
      let applied = current.isEmpty ? (pages.isEmpty ? openingDrop : 0) : line.gapBefore
      current.append(line)
      used += applied + line.height
    }
    flush()
    return pages
  }

  public static func anchorLine(for place: ReadingPlace, in lines: [LaidLine]) -> LaidLine? {
    let matches = lines.filter { $0.blockID == place.blockID }
    guard !matches.isEmpty else { return nil }
    return matches.last { $0.fraction <= place.fraction + 0.000_001 } ?? matches[0]
  }

  public static func pageIndex(ofLineID id: String, in pages: [ReaderPage]) -> Int {
    pages.first { $0.lines.contains { $0.id == id } }?.index ?? 0
  }

  public static func spread(at index: Int, pages: [ReaderPage]) -> SpreadWindow? {
    let firstIndex = index * 2
    guard pages.indices.contains(firstIndex) else { return nil }
    let secondIndex = firstIndex + 1
    let second = pages.indices.contains(secondIndex) ? pages[secondIndex] : nil
    return SpreadWindow(index: index, first: pages[firstIndex], second: second)
  }

  public static func spread(containing place: ReadingPlace, pages: [ReaderPage]) -> SpreadWindow? {
    let lines = pages.flatMap(\.lines)
    guard let line = anchorLine(for: place, in: lines) else {
      return spread(at: 0, pages: pages)
    }
    let page = pageIndex(ofLineID: line.id, in: pages)
    return spread(at: page / 2, pages: pages)
  }

  public static func place(for page: ReaderPage, bookID: String) -> ReadingPlace? {
    guard let line = page.lines.first else { return nil }
    return ReadingPlace(bookID: bookID, blockID: line.blockID, fraction: line.fraction)
  }
}
