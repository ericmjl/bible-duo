import BibleDuoCore
import SwiftUI

struct SpreadReader: View {
  let panes: PanePair
  let firstBox: ViewBox
  let secondBox: ViewBox
  let pages: [ReaderPage]
  let place: ReadingPlace
  let bookID: String
  let points: Int
  @Binding var pointsBinding: Int
  var onPlace: (ReadingPlace) -> Void

  var body: some View {
    let window = PagePlanner.spread(containing: place, pages: pages)
    ZStack(alignment: .topLeading) {
      pane(page: window?.first, box: firstBox, showsControls: false)
      pane(page: window?.second, box: secondBox, showsControls: true)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .contentShape(Rectangle())
    .gesture(turnGesture)
    .accessibilityAction(named: "Previous Page") { turn(by: -1) }
    .accessibilityAction(named: "Next Page") { turn(by: 1) }
    .background(.background)
  }

  private func pane(page: ReaderPage?, box: ViewBox, showsControls: Bool) -> some View {
    PaneColumn(
      lines: page?.lines ?? [], points: points, showsControls: showsControls,
      pointsBinding: $pointsBinding
    )
    .frame(width: box.width, height: box.height, alignment: .topLeading)
    .position(x: box.x + box.width / 2, y: box.y + box.height / 2)
  }

  private var turnGesture: some Gesture {
    DragGesture(minimumDistance: 28).onEnded { value in
      let travel = panes.axis == .sideBySide ? value.translation.width : value.translation.height
      if travel <= -36 {
        turn(by: 1)
      } else if travel >= 36 {
        turn(by: -1)
      }
    }
  }

  private func turn(by delta: Int) {
    guard let window = PagePlanner.spread(containing: place, pages: pages) else { return }
    guard let next = PagePlanner.spread(at: window.index + delta, pages: pages) else { return }
    guard let nextPlace = PagePlanner.place(for: next.first, bookID: bookID) else { return }
    onPlace(nextPlace)
  }
}

private struct PaneColumn: View {
  let lines: [LaidLine]
  let points: Int
  let showsControls: Bool
  @Binding var pointsBinding: Int

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
          LineText(line: line, points: points, suppressGap: index == 0)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      FontSizeBar(points: $pointsBinding)
        .opacity(showsControls ? 1 : 0)
        .allowsHitTesting(showsControls)
        .accessibilityHidden(!showsControls)
    }
  }
}
