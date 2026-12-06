import Testing

@testable import BibleDuoCore

@Test func poetryIndentStepsByLevel() {
  #expect(PoetryIndent.leading(indent: 0) == 0)
  #expect(PoetryIndent.leading(indent: 1) == 16)
  #expect(PoetryIndent.leading(indent: 2) == 32)
  #expect(PoetryIndent.leading(indent: 3) == 48)
  #expect(PoetryIndent.leading(indent: -2) == 0)
}
