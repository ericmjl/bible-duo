import BibleDuoCore
import SwiftUI

enum ReadingSurface {
  case spread(PanePair, SpreadFrames)
  case notebook(ViewBox)
}

struct SpreadReader: View {
  var surface: ReadingSurface
  let pages: [ReaderPage]
  let place: ReadingPlace
  let bookID: String
  let points: Int
  @Binding var pointsBinding: Int
  var rowHeight: Double
  var pageHeight: Double
  var onPlace: (ReadingPlace) -> Void

  @State private var controlsVisible = false
  @State private var hideToken = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .topLeading) {
      turner
      controls
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .accessibilityAction(named: "Previous Page") { turn(by: -1) }
    .accessibilityAction(named: "Next Page") { turn(by: 1) }
    .accessibilityAction(named: "Smaller") { step(by: -1) }
    .accessibilityAction(named: "Larger") { step(by: 1) }
    .background(.background)
  }

  private var style: PageTurnStyle {
    switch surface {
    case .notebook:
      return reduceMotion ? .slideSingle : .curlSingle
    case .spread(let panes, _):
      switch panes.axis {
      case .sideBySide:
        return reduceMotion ? .slideSpread : .curlSpread
      case .stacked:
        // A page curl's spine is vertical. The horizontal crease gets a vertical slide.
        return .slideStacked
      }
    }
  }

  @ViewBuilder
  private var turner: some View {
    let turner = PageTurner(
      pages: turnPages,
      pageCount: pages.count,
      style: style,
      pageIndex: pageIndex,
      points: points,
      rowHeight: rowHeight,
      onPage: open,
      onToggleControls: toggleControls
    )
    .id(style)
    if let book = bookFrame {
      Color.clear
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
          turner
            .frame(width: book.width, height: book.height)
            .offset(x: book.x, y: book.y)
        }
    } else {
      turner.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }

  @ViewBuilder
  private var controls: some View {
    let shown = controlsVisible
    let nudge = PageMetrics.at(PageMetrics.verticalMargin, points: Double(points)) / 2
    switch surface {
    case .spread(let panes, let frames) where panes.axis == .sideBySide:
      fontControl(showsLarger: false)
        .position(x: frames.first.midX, y: frames.first.maxY + nudge)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
      fontControl(showsSmaller: false)
        .position(x: frames.second.midX, y: frames.second.maxY + nudge)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
    case .spread(_, let frames):
      fontControl()
        .position(x: frames.second.midX, y: frames.second.maxY + nudge)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
    case .notebook(let column):
      fontControl()
        .position(x: column.midX, y: column.maxY + nudge)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
    }
  }

  private func fontControl(showsSmaller: Bool = true, showsLarger: Bool = true) -> some View {
    FontSizeControls(
      points: $pointsBinding,
      showsSmaller: showsSmaller,
      showsLarger: showsLarger,
      onAdjust: scheduleHide
    )
  }

  private var bookFrame: ViewBox? {
    guard case .spread(let panes, let frames) = surface, panes.axis == .sideBySide else {
      return nil
    }
    return ViewBox(
      x: frames.firstPage.x,
      y: frames.firstPage.y,
      width: frames.secondPage.maxX - frames.firstPage.x,
      height: max(frames.firstPage.height, frames.secondPage.height)
    )
  }

  private var pageIndex: Int {
    let lines = pages.flatMap(\.lines)
    guard let line = PagePlanner.anchorLine(for: place, in: lines) else { return 0 }
    let index = PagePlanner.pageIndex(ofLineID: line.id, in: pages)
    return style.spreads ? PageCatalog.spreadStart(containing: index) : index
  }

  private var turnPages: [TurnPage] {
    switch surface {
    case .notebook(let column):
      return pages.map { page in
        TurnPage(
          index: page.index,
          columns: [
            TurnColumn(
              id: "n\(page.index)",
              lines: page.lines,
              box: column,
              openingRows: openingRows(for: page)
            )
          ]
        )
      }
    case .spread(_, let frames):
      switch style {
      case .curlSpread:
        return pages.map { page in
          let text = page.index.isMultiple(of: 2) ? frames.first : frames.second
          let pageRect = page.index.isMultiple(of: 2) ? frames.firstPage : frames.secondPage
          return TurnPage(
            index: page.index,
            columns: [
              TurnColumn(
                id: "c\(page.index)",
                lines: page.lines,
                box: relative(text, to: pageRect),
                openingRows: openingRows(for: page)
              )
            ]
          )
        }
      case .slideSpread:
        return spreads(frames, originX: frames.firstPage.x, originY: frames.firstPage.y)
      case .slideStacked:
        return spreads(frames, originX: 0, originY: 0)
      case .curlSingle, .slideSingle:
        return []
      }
    }
  }

  private func spreads(_ frames: SpreadFrames, originX: Double, originY: Double) -> [TurnPage] {
    var result: [TurnPage] = []
    var index = 0
    while index < pages.count {
      let left = pages[index]
      var columns = [
        TurnColumn(
          id: "s\(left.index)",
          lines: left.lines,
          box: shifted(frames.first, originX: originX, originY: originY),
          openingRows: openingRows(for: left)
        )
      ]
      if index + 1 < pages.count {
        let right = pages[index + 1]
        columns.append(
          TurnColumn(
            id: "s\(right.index)",
            lines: right.lines,
            box: shifted(frames.second, originX: originX, originY: originY),
            openingRows: openingRows(for: right)
          )
        )
      }
      result.append(TurnPage(index: left.index, columns: columns))
      index += 2
    }
    return result
  }

  private func relative(_ text: ViewBox, to page: ViewBox) -> ViewBox {
    shifted(text, originX: page.x, originY: page.y)
  }

  private func shifted(_ text: ViewBox, originX: Double, originY: Double) -> ViewBox {
    ViewBox(
      x: text.x - originX, y: text.y - originY, width: text.width, height: text.height)
  }

  private func openingRows(for page: ReaderPage) -> Int {
    guard page.index == 0 else { return 0 }
    let drop = PageMetrics.at(PageMetrics.openingDrop, points: Double(points))
    return BaselineGrid.openingRows(drop: drop, pageHeight: pageHeight, rowHeight: rowHeight)
  }

  private func open(_ index: Int) {
    guard pages.indices.contains(index) else { return }
    guard let next = PagePlanner.place(for: pages[index], bookID: bookID) else { return }
    guard next != place else { return }
    hideControls()
    onPlace(next)
  }

  private func turn(by delta: Int) {
    let next: Int?
    if style.spreads {
      next =
        delta > 0
        ? PageCatalog.nextSpreadStart(currentPage: pageIndex, pageCount: pages.count)
        : PageCatalog.previousSpreadStart(currentPage: pageIndex)
    } else {
      next =
        delta > 0
        ? PageCatalog.nextPage(after: pageIndex, pageCount: pages.count)
        : PageCatalog.previousPage(before: pageIndex)
    }
    guard let next else { return }
    open(next)
  }

  private func toggleControls() {
    setControlsVisible(!controlsVisible)
  }

  private func hideControls() {
    setControlsVisible(false)
  }

  private func setControlsVisible(_ visible: Bool) {
    if reduceMotion {
      controlsVisible = visible
    } else {
      withAnimation(.easeOut(duration: 0.25)) {
        controlsVisible = visible
      }
    }
    if visible {
      scheduleHide()
    }
  }

  private func scheduleHide() {
    hideToken += 1
    let token = hideToken
    let seconds = PageMetrics.controlsVisibleSeconds
    Task { @MainActor in
      try? await Task.sleep(for: .seconds(seconds))
      if token == hideToken {
        setControlsVisible(false)
      }
    }
  }

  private func step(by direction: Int) {
    let size = FontSize(points: pointsBinding)
    pointsBinding = direction < 0 ? size.smaller().points : size.larger().points
  }
}

extension ViewBox {
  fileprivate var midX: Double { x + width / 2 }
}
