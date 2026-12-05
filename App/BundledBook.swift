import BibleDuoCore
import Foundation

enum BundledBook {
  static func load(resource name: String) throws -> Book {
    guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
      throw BundledBookError.missingResource(name)
    }
    return try Book.decode(from: Data(contentsOf: url))
  }
}

enum BundledBookError: Error {
  case missingResource(String)
}
