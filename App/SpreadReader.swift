import BibleDuoCore
import SwiftUI

struct SpreadReader: View {
  let panes: PanePair
  let frames: SpreadFrames
  let pages: [ReaderPage]
  let place: ReadingPlace
  let bookID: String
  let points: Int
  @Binding var pointsBinding: Int
  var onPlace: (ReadingPlace) -> Void

  @State private var controlsVisible = false
  @State private var hideToken = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let window = PagePlanner.spread(containing: place, pages: pages)
    ZStack(alignment: .topLeading) {
      ZStack(alignment: .topLeading) {
        page(window?.first, in: frames.first)
        page(window?.second, in: frames.second)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .contentShape(Rectangle())
      .gesture(pageGesture)
      controls
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .accessibilityAction(named: "Previous Page") { turn(by: -1) }
    .accessibilityAction(named: "Next Page") { turn(by: 1) }
    .accessibilityAction(named: "Smaller") { step(by: -1) }
    .accessibilityAction(named: "Larger") { step(by: 1) }
    .background(.background)
  }

  private func page(_ readerPage: ReaderPage?, in block: ViewBox) -> some View {
    let drop =
      readerPage?.index == 0
      ? PageMetrics.at(PageMetrics.openingDrop, points: Double(points)) : 0
    VStack(alignment: .leading, spacing: 0) {
      ForEach(Array((readerPage?.lines ?? []).enumerated()), id: \.element.id) { index, line in
        LineText(line: line, points: points, suppressGap: index == 0)
      }
    }
    .padding(.top, drop)
    .frame(width: block.width, height: block.height, alignment: .topLeading)
    .clipped()
    .position(x: block.x + block.width / 2, y: block.y + block.height / 2)
  }

  @ViewBuilder
  private var controls: some View {
    let shown = controlsVisible
    let nudge = PageMetrics.at(PageMetrics.verticalMargin, points: Double(points)) / 2
    if panes.axis == .sideBySide {
      FontSizeControls(points: $pointsBinding, showsLarger: false, onAdjust: scheduleHide)
        .position(x: frames.first.x + frames.first.width / 2, y: frames.first.maxY + nudge)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
      FontSizeControls(points: $pointsBinding, showsSmaller: false, onAdjust: scheduleHide)
        .position(x: frames.second.x + frames.second.width / 2, y: frames.second.maxY + nudge)
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
    } else {
      FontSizeControls(points: $pointsBinding, onAdjust: scheduleHide)
        .position(
          x: frames.second.x + frames.second.width / 2,
          y: frames.second.maxY + nudge
        )
        .opacity(shown ? 1 : 0)
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
    }
  }

  private var pageGesture: some Gesture {
    DragGesture(minimumDistance: 0).onEnded { value in
      let travel = panes.axis == .sideBySide ? value.translation.width : value.translation.height
      if travel <= -36 {
        hideControls()
        turn(by: 1)
      } else if travel >= 36 {
        hideControls()
        turn(by: -1)
      } else if abs(value.translation.width) < 12, abs(value.translation.height) < 12 {
        toggleControls()
      }
    }
  }

  private func turn(by delta: Int) {
    guard let window = PagePlanner.spread(containing: place, pages: pages) else { return }
    guard let next = PagePlanner.spread(at: window.index + delta, pages: pages) else { return }
    guard let nextPlace = PagePlanner.place(for: next.first, bookID: bookID) else { return }
    onPlace(nextPlace)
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
