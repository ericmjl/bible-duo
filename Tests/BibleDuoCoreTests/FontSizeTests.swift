import Testing

@testable import BibleDuoCore

@Test func fontSizeDefaultsAndBounds() {
  let size = FontSize(points: FontSize.defaultPoints)
  #expect(FontSize.storageKey == "fontSizePoints")
  #expect(size.points == 20)
  #expect(size.canShrink)
  #expect(size.canGrow)
  #expect(size.smaller().points == 18)
  #expect(size.larger().points == 22)
}

@Test func fontSizeClampsTheEnds() {
  let tiny = FontSize(points: 1)
  #expect(tiny.points == 16)
  #expect(!tiny.canShrink)
  #expect(tiny.smaller().points == 16)

  let huge = FontSize(points: 100)
  #expect(huge.points == 30)
  #expect(!huge.canGrow)
  #expect(huge.larger().points == 30)
}

@Test func fontSizeStepFromAnOddStoredValue() {
  let size = FontSize(points: 17)
  #expect(size.points == 17)
  #expect(size.canShrink)
  #expect(size.smaller().points == 16)
  #expect(size.larger().points == 19)
}
