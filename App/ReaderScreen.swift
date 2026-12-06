import BibleDuoCore
import SwiftUI

struct ReaderScreen: View {
  let book: Book
  @Binding var points: Int
  @Binding var place: ReadingPlace

  var body: some View {
    GeometryReader { proxy in
      let safe = boxInsets(proxy.safeAreaInsets)
      let region = division(in: proxy)
      let chrome = readerChrome(
        viewWidth: Double(proxy.size.width),
        viewHeight: Double(proxy.size.height),
        division: region
      )
      let measure = SerifMeasure(points: CGFloat(points))
      let portrait = proxy.size.height >= proxy.size.width
      if region == nil, portrait {
        notebook(in: proxy, safe: safe, measure: measure)
      } else {
        switch chrome {
        case .vertical:
          vertical(in: proxy, safe: safe, measure: measure)
        case .spread(let panes):
          spread(
            panes, fold: region?.fold ?? panes.crease, in: proxy, safe: safe, measure: measure)
        }
      }
    }
    // Full-bleed, then inset once from safeAreaInsets, so the sensor is not padded twice.
    .ignoresSafeArea()
  }

  private func vertical(in proxy: GeometryProxy, safe: BoxInsets, measure: SerifMeasure)
    -> some View
  {
    let column = columnFrame(
      viewWidth: Double(proxy.size.width),
      viewHeight: Double(proxy.size.height),
      safeArea: safe,
      occlusions: occlusionBoxes(in: proxy),
      fontPoints: Double(points)
    )
    let lines = LineLayout.lay(
      book: book, width: column.width, measure: measure, points: Double(points))
    return VerticalReader(
      lines: lines,
      column: column,
      safeTop: safe.top,
      viewHeight: Double(proxy.size.height),
      place: place,
      bookID: book.id,
      points: points,
      pointsBinding: $points,
      pinToken: "vertical-\(points)-\(Int(column.width / 4))",
      onPlace: { place = $0 }
    )
  }

  private func notebook(in proxy: GeometryProxy, safe: BoxInsets, measure: SerifMeasure)
    -> some View
  {
    let column = columnFrame(
      viewWidth: Double(proxy.size.width),
      viewHeight: Double(proxy.size.height),
      safeArea: safe,
      occlusions: occlusionBoxes(in: proxy),
      fontPoints: Double(points)
    )
    let rowHeight = self.rowHeight(measure)
    let pageHeight = max(1, column.height - PageMetrics.layoutSlack)
    let opening = PageMetrics.at(PageMetrics.openingDrop, points: Double(points))
    let lines = LineLayout.lay(
      book: book, width: max(24, column.width), measure: measure, points: Double(points))
    let pages = PagePlanner.paginate(
      lines, pageHeight: pageHeight, openingDrop: opening, rowHeight: rowHeight)
    return SpreadReader(
      surface: .notebook(column),
      pages: pages,
      place: place,
      bookID: book.id,
      points: points,
      pointsBinding: $points,
      rowHeight: rowHeight,
      pageHeight: pageHeight,
      onPlace: { place = $0 }
    )
  }

  private func spread(
    _ panes: PanePair,
    fold: ViewBox,
    in proxy: GeometryProxy,
    safe: BoxInsets,
    measure: SerifMeasure
  ) -> some View {
    let frames = spreadFrames(
      panes: panes,
      fold: fold,
      viewWidth: Double(proxy.size.width),
      viewHeight: Double(proxy.size.height),
      safeArea: safe,
      occlusions: occlusionBoxes(in: proxy),
      fontPoints: Double(points)
    )
    let rowHeight = self.rowHeight(measure)
    let pageHeight = max(1, frames.first.height - PageMetrics.layoutSlack)
    let opening = PageMetrics.at(PageMetrics.openingDrop, points: Double(points))
    let lines = LineLayout.lay(
      book: book, width: max(24, frames.measure), measure: measure, points: Double(points))
    let pages = PagePlanner.paginate(
      lines, pageHeight: pageHeight, openingDrop: opening, rowHeight: rowHeight)
    return SpreadReader(
      surface: .spread(panes, frames),
      pages: pages,
      place: place,
      bookID: book.id,
      points: points,
      pointsBinding: $points,
      rowHeight: rowHeight,
      pageHeight: pageHeight,
      onPlace: { place = $0 }
    )
  }

  private func rowHeight(_ measure: SerifMeasure) -> Double {
    BaselineGrid.rowHeight(
      bodyLineHeight: measure.lineHeight(scale: 1), points: Double(points))
  }
}
