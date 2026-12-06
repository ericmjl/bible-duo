import Foundation

enum FixtureError: Error {
  case missing(String)
}

enum Fixture {
  static func data(_ relative: String) throws -> Data {
    try Data(contentsOf: url(relative))
  }

  static func url(_ relative: String) throws -> URL {
    let parts = relative.split(separator: "/").map(String.init)
    var cursor = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    for _ in 0..<8 {
      var candidate = cursor
      for part in parts {
        candidate.appendPathComponent(part)
      }
      if FileManager.default.fileExists(atPath: candidate.path) {
        return candidate
      }
      cursor.deleteLastPathComponent()
    }
    throw FixtureError.missing(relative)
  }
}
