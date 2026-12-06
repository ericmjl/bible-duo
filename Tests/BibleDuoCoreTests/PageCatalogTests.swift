import Testing

@testable import BibleDuoCore

@Test func adjacentPagesStopAtTheEnds() {
  #expect(PageCatalog.previousPage(before: 0) == nil)
  #expect(PageCatalog.nextPage(after: 0, pageCount: 1) == nil)
  #expect(PageCatalog.nextPage(after: 4, pageCount: 5) == nil)
  #expect(PageCatalog.previousPage(before: 4) == 3)
  #expect(PageCatalog.nextPage(after: 2, pageCount: 5) == 3)
}

@Test func spreadStepsByTwoPages() {
  #expect(PageCatalog.spreadStart(containing: 0) == 0)
  #expect(PageCatalog.spreadStart(containing: 1) == 0)
  #expect(PageCatalog.spreadStart(containing: 2) == 2)
  #expect(PageCatalog.spreadStart(containing: 3) == 2)
  #expect(PageCatalog.nextSpreadStart(currentPage: 0, pageCount: 5) == 2)
  #expect(PageCatalog.nextSpreadStart(currentPage: 1, pageCount: 5) == 2)
  #expect(PageCatalog.previousSpreadStart(currentPage: 2) == 0)
  #expect(PageCatalog.previousSpreadStart(currentPage: 3) == 0)
}

@Test func firstAndLastSpreadHaveNoNeighbor() {
  let pageCount = 5
  #expect(PageCatalog.previousSpreadStart(currentPage: 0) == nil)
  #expect(PageCatalog.previousSpreadStart(currentPage: 1) == nil)
  #expect(PageCatalog.nextSpreadStart(currentPage: 4, pageCount: pageCount) == nil)
  #expect(PageCatalog.nextSpreadStart(currentPage: 3, pageCount: pageCount) == 4)
  #expect(PageCatalog.previousSpreadStart(currentPage: 4) == 2)
  #expect(PageCatalog.nextPage(after: pageCount - 1, pageCount: pageCount) == nil)
  #expect(PageCatalog.previousPage(before: 0) == nil)
}
