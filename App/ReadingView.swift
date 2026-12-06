import BibleDuoCore
import SwiftUI

/// Vertical reading. Cover pages and the fold come in later stories.
struct ReadingView: View {
  let book: Book

  @AppStorage(FontSize.storageKey) private var storedPoints = FontSize.defaultPoints

  private var fontSize: FontSize {
    FontSize(points: storedPoints)
  }

  var body: some View {
    // The bar is a sibling of the scroll view. safeAreaInset still let the
    // last line sit under the bar on iOS 27.2.
    VStack(spacing: 0) {
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 22) {
          ForEach(book.blocks) { block in
            BlockText(block: block, points: fontSize.points)
          }
        }
        .padding(.horizontal, 22)
        .padding(.top, 28)
        .padding(.bottom, 20)
        .frame(maxWidth: 640, alignment: .leading)
        .frame(maxWidth: .infinity)
      }
      FontSizeBar(points: $storedPoints)
    }
    .background(.background)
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
