import BibleDuoCore
import SwiftUI

struct ReaderScreen: View {
  let book: Book
  @Binding var points: Int
  @Binding var place: ReadingPlace

  var body: some View {
    GeometryReader { proxy in
      let chrome = readerChrome(
        viewWidth: Double(proxy.size.width),
        viewHeight: Double(proxy.size.height),
        division: division(in: proxy)
      )
      let measure = SerifMeasure(points: CGFloat(points))
      switch chrome {
      case .vertical:
        vertical(in: proxy, measure: measure)
      case .spread(let panes):
        spread(panes, in: proxy, measure: measure)
      }
    }
  }

  private func vertical(in proxy: GeometryProxy, measure: SerifMeasure) -> some View {
    let width = max(24, min(Double(proxy.size.width) - 44, 640))
    let lines = LineLayout.lay(book: book, width: width, measure: measure)
    return VerticalReader(
      lines: lines,
      place: place,
      bookID: book.id,
      points: points,
      pointsBinding: $points,
      pinToken: "vertical-\(points)-\(Int(width / 4))",
      onPlace: { place = $0 }
    )
  }

  private func spread(_ panes: PanePair, in proxy: GeometryProxy, measure: SerifMeasure)
    -> some View
  {
    let occlusions = occlusionBoxes(in: proxy)
    let first = contentBox(page: panes.first, occlusions: occlusions, margin: 16)
    let second = contentBox(page: panes.second, occlusions: occlusions, margin: 16)
    let width = max(24, min(first.width, second.width))
    // A few points of slack, because SwiftUI's line box can sit a hair taller than Core Text.
    let pageHeight = max(
      1, min(first.height, second.height) - Double(FontSizeBar.reservedHeight) - 8)
    let lines = LineLayout.lay(book: book, width: width, measure: measure)
    let pages = PagePlanner.paginate(lines, pageHeight: pageHeight)
    return SpreadReader(
      panes: panes,
      firstBox: first,
      secondBox: second,
      pages: pages,
      place: place,
      bookID: book.id,
      points: points,
      pointsBinding: $points,
      onPlace: { place = $0 }
    )
  }
}
