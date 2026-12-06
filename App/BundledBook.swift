import BibleDuoCore
import Foundation

enum BundledBookError: Error {
  case missingCatalog
  case missingBook(String)
}

enum BundledBook {
  /// Loads a book through `catalog.json`, so the catalog and the book file both have to be in the app.
  static func load(id: String = "RUT") throws -> Book {
    guard let catalogURL = catalogURL() else {
      throw BundledBookError.missingCatalog
    }
    let catalog = try JSONDecoder().decode(TextCatalog.self, from: Data(contentsOf: catalogURL))
    guard let relative = catalog.file(for: id) else {
      throw BundledBookError.missingBook(id)
    }
    let bookURL = bookFileURL(catalogURL: catalogURL, relativeFile: relative)
    guard FileManager.default.fileExists(atPath: bookURL.path) else {
      throw BundledBookError.missingBook(id)
    }
    return try Book.decode(from: Data(contentsOf: bookURL))
  }

  /// Folder references land at `bundle/catalog.json`. A flat copy lands at `catalog.json`.
  static func catalogURL() -> URL? {
    guard let root = Bundle.main.resourceURL else { return nil }
    let relatives = ["bundle/catalog.json", "catalog.json", "text/bundle/catalog.json"]
    for relative in relatives {
      let url = root.appendingPathComponent(relative)
      if FileManager.default.fileExists(atPath: url.path) {
        return url
      }
    }
    if let url = Bundle.main.url(
      forResource: "catalog", withExtension: "json", subdirectory: "bundle")
    {
      return url
    }
    return Bundle.main.url(forResource: "catalog", withExtension: "json")
  }
}
