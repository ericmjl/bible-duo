import Testing

@testable import BibleDuoCore

private let measure = FixedAdvanceMeasure(advance: 10, lineHeight: 10)

private func line(
  _ id: String,
  block: String,
  fraction: Double,
  height: Double = 10,
  gap: Double = 0
) -> LaidLine {
  LaidLine(
    id: id,
    blockID: block,
    fraction: fraction,
    text: id,
    indent: 0,
    height: height,
    gapBefore: gap,
    scale: 1,
    italic: false,
    isHeading: false
  )
}

@Test func wrapBreaksOnSpaces() {
  let lines = LineLayout.wrap("aa bb cc", width: 25, scale: 1, measure: measure)
  #expect(lines == ["aa", "bb", "cc"])
}

@Test func wrapKeepsAWideWordWhole() {
  let lines = LineLayout.wrap("abcdefghij", width: 30, scale: 1, measure: measure)
  #expect(lines == ["abcdefghij"])
}

@Test func poetryKeepsIndentAndWrapsTheNarrowMeasure() {
  let book = Book(
    id: "PSA",
    name: "Psalms",
    title: "The Psalms",
    blocks: [
      Block(
        id: "PSA.0003",
        kind: .poetry,
        lines: [
          PoetryLine(indent: 1, text: "aa bb"),
          PoetryLine(indent: 2, text: "cc"),
        ],
        ref: VerseRef(chapter: 1, verse: 1)
      )
    ]
  )
  // Indent 1 is 16pt, so the wrap width is 40 - 16 = 24. "aa bb" is 50 wide and splits.
  let laid = LineLayout.lay(book: book, width: 40, measure: measure)
  #expect(laid.map(\.text) == ["aa", "bb", "cc"])
  #expect(laid.map(\.indent) == [16, 16, 32])
  #expect(laid.map(\.blockID) == ["PSA.0003", "PSA.0003", "PSA.0003"])
}

@Test func paginationStartsANewPageWhenTheNextLineDoesNotFit() {
  let lines = [
    line("a", block: "B", fraction: 0),
    line("b", block: "B", fraction: 0.5, gap: 0),
    line("c", block: "B", fraction: 1, gap: 0),
  ]
  let pages = PagePlanner.paginate(lines, pageHeight: 25)
  #expect(pages.count == 2)
  #expect(pages[0].lines.map(\.id) == ["a", "b"])
  #expect(pages[1].lines.map(\.id) == ["c"])
}

@Test func openingDropShortensOnlyTheFirstPage() {
  let lines = (0..<6).map { index in
    line("L\(index)", block: "B", fraction: Double(index) / 5)
  }
  let pages = PagePlanner.paginate(lines, pageHeight: 30, openingDrop: 10)
  #expect(pages[0].lines.count == 2)
  #expect(pages[1].lines.count == 3)
}

@Test func titleGapFollowsTheHeadings() {
  let book = Book(
    id: "RUT",
    name: "Ruth",
    title: "The Book of Ruth",
    blocks: [
      Block(
        id: "H2", kind: .heading, text: "The Book of", level: 2, ref: VerseRef(chapter: 0, verse: 0)
      ),
      Block(id: "H1", kind: .heading, text: "Ruth", level: 1, ref: VerseRef(chapter: 0, verse: 0)),
      Block(id: "P", kind: .paragraph, text: "In the days", ref: VerseRef(chapter: 1, verse: 1)),
    ]
  )
  let laid = LineLayout.lay(book: book, width: 200, measure: measure)
  #expect(laid.map(\.gapBefore) == [0, PageMetrics.headingGap, PageMetrics.titleGap])
}

@Test func paginationHonorsTheParagraphGap() {
  let lines = [
    line("a", block: "B1", fraction: 0),
    line("b", block: "B2", fraction: 0, gap: 10),
  ]
  let pages = PagePlanner.paginate(lines, pageHeight: 25)
  #expect(pages.map { $0.lines.map(\.id) } == [["a"], ["b"]])
}

@Test func placeLandsOnTheSpreadThatContainsTheLine() throws {
  let lines = (0..<6).map { index in
    line("L\(index)", block: "B", fraction: Double(index) / 5)
  }
  let pages = PagePlanner.paginate(lines, pageHeight: 20)
  #expect(pages.count == 3)
  let place = ReadingPlace(bookID: "RUT", blockID: "B", fraction: 0.8)
  let window = try #require(PagePlanner.spread(containing: place, pages: pages))
  #expect(window.index == 1)
  #expect(window.first.lines.map(\.id) == ["L4", "L5"])
  #expect(window.second == nil)
  let opened = try #require(PagePlanner.place(for: window.first, bookID: "RUT"))
  #expect(opened == ReadingPlace(bookID: "RUT", blockID: "B", fraction: 0.8))
}

@Test func gridPagesShareABottomRow() {
  let lines = [
    line("a", block: "B", fraction: 0, height: 20),
    line("b", block: "B", fraction: 0.3, height: 10),
    line("c", block: "B", fraction: 0.6, height: 10),
    line("d", block: "B", fraction: 1, height: 20),
  ]
  let row = 12.0
  let pages = PagePlanner.paginate(lines, pageHeight: 40, rowHeight: row)
  #expect(pages.map { $0.lines.map(\.id) } == [["a", "b"], ["c", "d"]])
  let used = pages.map { page in
    page.lines.enumerated().reduce(0) { sum, item in
      sum
        + BaselineGrid.lineRows(
          height: item.element.height,
          gapBefore: item.element.gapBefore,
          isFirstOnPage: item.offset == 0,
          rowHeight: row
        )
    }
  }
  #expect(used == [3, 3])
}

@Test func gridOpeningDropShortensOnlyTheFirstPage() {
  let lines = (0..<5).map { index in
    line("L\(index)", block: "B", fraction: Double(index) / 4)
  }
  let pages = PagePlanner.paginate(lines, pageHeight: 40, openingDrop: 12, rowHeight: 12)
  #expect(pages[0].lines.count == 2)
  #expect(pages[1].lines.count == 3)
}

@Test func turningASpreadStoresTheFirstLineOfTheNextOpening() throws {
  let lines = (0..<8).map { index in
    line("L\(index)", block: "B", fraction: Double(index) / 7)
  }
  let pages = PagePlanner.paginate(lines, pageHeight: 20)
  let next = try #require(PagePlanner.spread(at: 1, pages: pages))
  let place = try #require(PagePlanner.place(for: next.first, bookID: "RUT"))
  #expect(place.fraction == 4.0 / 7.0)
  let back = try #require(PagePlanner.spread(containing: place, pages: pages))
  #expect(back.index == 1)
}
