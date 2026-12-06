import Foundation

/// The committed `catalog.json`. Extra fields in the file are ignored.
public struct TextCatalog: Equatable, Sendable, Codable {
  public struct Entry: Equatable, Sendable, Codable {
    public var id: String
    public var file: String

    public init(id: String, file: String) {
      self.id = id
      self.file = file
    }
  }

  public var books: [Entry]

  public init(books: [Entry]) {
    self.books = books
  }

  public func file(for bookID: String) -> String? {
    books.first { $0.id == bookID }?.file
  }
}

/// `file` in the catalog is relative to the catalog's directory (`books/RUT.json`).
public func bookFileURL(catalogURL: URL, relativeFile: String) -> URL {
  var url = catalogURL.deletingLastPathComponent()
  for part in relativeFile.split(separator: "/") where !part.isEmpty {
    url.appendPathComponent(String(part))
  }
  return url
}
