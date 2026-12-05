import Foundation

public struct VerseRef: Equatable, Sendable, Codable {
  public var chapter: Int
  public var verse: Int

  public init(chapter: Int, verse: Int) {
    self.chapter = chapter
    self.verse = verse
  }
}

public struct PoetryLine: Equatable, Sendable, Codable {
  public var indent: Int
  public var text: String

  public init(indent: Int, text: String) {
    self.indent = indent
    self.text = text
  }
}

public enum BlockKind: String, Equatable, Sendable, Codable {
  case heading
  case paragraph
  case poetry
  case speaker
  case list
}

public struct Block: Equatable, Sendable, Codable, Identifiable {
  public var id: String
  public var kind: BlockKind
  public var text: String?
  public var lines: [PoetryLine]?
  public var level: Int?
  /// Hidden chapter and verse. A later anchor may read it. Views show `visibleText`.
  public var ref: VerseRef

  public init(
    id: String,
    kind: BlockKind,
    text: String? = nil,
    lines: [PoetryLine]? = nil,
    level: Int? = nil,
    ref: VerseRef
  ) {
    self.id = id
    self.kind = kind
    self.text = text
    self.lines = lines
    self.level = level
    self.ref = ref
  }

  /// Words the reader shows, in order. Empty lines are omitted.
  public var visibleText: [String] {
    switch kind {
    case .poetry:
      return (lines ?? []).map(\.text).filter { !$0.isEmpty }
    case .heading, .paragraph, .speaker, .list:
      guard let text, !text.isEmpty else { return [] }
      return [text]
    }
  }
}

public struct Book: Equatable, Sendable, Codable, Identifiable {
  public var id: String
  public var name: String
  public var title: String
  public var blocks: [Block]

  public init(id: String, name: String, title: String, blocks: [Block]) {
    self.id = id
    self.name = name
    self.title = title
    self.blocks = blocks
  }

  public static func decode(from data: Data) throws -> Book {
    try JSONDecoder().decode(Book.self, from: data)
  }
}
