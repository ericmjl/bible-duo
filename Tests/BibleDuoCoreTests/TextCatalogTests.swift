import Foundation
import Testing

@testable import BibleDuoCore

@Test func catalogFilePathStaysBesideTheCatalog() {
  let catalog = URL(fileURLWithPath: "/tmp/bundle/catalog.json")
  let book = bookFileURL(catalogURL: catalog, relativeFile: "books/RUT.json")
  #expect(book.path == "/tmp/bundle/books/RUT.json")
}

@Test func committedCatalogPointsAtRuth() throws {
  let catalogURL = try Fixture.url("text/bundle/catalog.json")
  let catalog = try JSONDecoder().decode(TextCatalog.self, from: Data(contentsOf: catalogURL))
  let file = try #require(catalog.file(for: "RUT"))
  let bookURL = bookFileURL(catalogURL: catalogURL, relativeFile: file)
  #expect(FileManager.default.fileExists(atPath: bookURL.path))
  let book = try Book.decode(from: Data(contentsOf: bookURL))
  #expect(book.id == "RUT")
}
