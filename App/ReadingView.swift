import BibleDuoCore
import SwiftUI

/// Chooses a vertical scroll or a two-page spread from the division region.
struct ReadingView: View {
  let book: Book

  @AppStorage(FontSize.storageKey) private var storedPoints = FontSize.defaultPoints
  @State private var place: ReadingPlace

  init(book: Book) {
    self.book = book
    _place = State(initialValue: ReadingPlace.opening(of: book))
  }

  var body: some View {
    ReaderScreen(book: book, points: $storedPoints, place: $place)
  }
}

#Preview("Ruth") {
  ReadingView(
    book: Book(
      id: "RUT",
      name: "Ruth",
      title: "The Book of Ruth",
      blocks: [
        Block(
          id: "RUT.0001",
          kind: .heading,
          text: "The Book of",
          level: 2,
          ref: VerseRef(chapter: 0, verse: 0)
        ),
        Block(
          id: "RUT.0002",
          kind: .heading,
          text: "Ruth",
          level: 1,
          ref: VerseRef(chapter: 0, verse: 0)
        ),
        Block(
          id: "RUT.0003",
          kind: .paragraph,
          text: "In the days when the judges judged, there was a famine in the land.",
          ref: VerseRef(chapter: 1, verse: 1)
        ),
      ]
    )
  )
}

#Preview("Poetry") {
  ReadingView(
    book: Book(
      id: "PSA",
      name: "Psalms",
      title: "The Psalms",
      blocks: [
        Block(
          id: "PSA.0003",
          kind: .poetry,
          lines: [
            PoetryLine(
              indent: 1,
              text: "Blessed is the man who does not walk in the counsel of the wicked,"
            ),
            PoetryLine(indent: 2, text: "nor stand on the path of sinners,"),
            PoetryLine(indent: 2, text: "nor sit in the seat of scoffers;"),
          ],
          ref: VerseRef(chapter: 1, verse: 1)
        )
      ]
    )
  )
}
