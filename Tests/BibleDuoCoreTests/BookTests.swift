import Foundation
import Testing

@testable import BibleDuoCore

@Test func bundledRuthHasNoApparatus() throws {
  let book = try Book.decode(from: Fixture.data("text/bundle/books/RUT.json"))
  #expect(book.id == "RUT")
  #expect(book.name == "Ruth")
  #expect(book.blocks.count == 44)
  #expect(book.blocks.first?.id == "RUT.0001")
  #expect(book.blocks.first?.text == "The Book of")
  #expect(book.blocks.dropFirst().first?.text == "Ruth")
  let paragraph = book.blocks.first { $0.kind == .paragraph }
  #expect(paragraph?.text?.hasPrefix("In the days when the judges judged") == true)
  #expect(book.blocks.allSatisfy { $0.kind == .heading || $0.kind == .paragraph })
  assertClean(book)
}

@Test func bundledPsalmsKeepPoetryIndents() throws {
  let book = try Book.decode(from: Fixture.data("text/bundle/books/PSA.json"))
  var indents = Set<Int>()
  var poetryCount = 0
  for block in book.blocks where block.kind == .poetry {
    poetryCount += 1
    let lines = try #require(block.lines)
    #expect(!lines.isEmpty)
    for line in lines {
      #expect((1...3).contains(line.indent))
      indents.insert(line.indent)
    }
  }
  #expect(poetryCount > 0)
  #expect(indents.contains(1))
  #expect(indents.contains(2))
  let opening = book.blocks.first { $0.kind == .poetry }?.lines?.first?.text ?? ""
  #expect(opening.hasPrefix("Blessed is the man"))
  assertClean(book)
}

private func assertClean(_ book: Book) {
  let ids = book.blocks.map(\.id)
  #expect(Set(ids).count == ids.count)
  for block in book.blocks {
    for text in block.visibleText {
      #expect(!text.contains("\\"))
      #expect(!text.contains("strong="))
    }
  }
}
