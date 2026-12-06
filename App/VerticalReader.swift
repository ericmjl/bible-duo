import BibleDuoCore
import SwiftUI

struct VerticalReader: View {
  let lines: [LaidLine]
  let column: ViewBox
  let viewHeight: Double
  let place: ReadingPlace
  let bookID: String
  let points: Int
  @Binding var pointsBinding: Int
  let pinToken: String
  var onPlace: (ReadingPlace) -> Void

  @State private var reportPlace = false
  @State private var controlsVisible = false
  @State private var hideToken = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
          ForEach(lines, id: \.id) { line in
            LineText(line: line, points: points)
              .id(line.id)
              .background {
                GeometryReader { geo in
                  Color.clear.preference(
                    key: LineFrameKey.self,
                    value: [
                      ViewportLine(
                        blockID: line.blockID,
                        fraction: line.fraction,
                        minY: Double(geo.frame(in: .named("column")).minY),
                        height: Double(geo.size.height)
                      )
                    ]
                  )
                }
              }
          }
        }
        .padding(.top, column.y + PageMetrics.at(PageMetrics.openingDrop, points: Double(points)))
        .padding(.bottom, max(0, viewHeight - column.maxY))
        .frame(width: column.width, alignment: .leading)
        .padding(.leading, column.x)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .coordinateSpace(name: "column")
      .onPreferenceChange(LineFrameKey.self) { frames in
        guard let next = topPlace(bookID: bookID, lines: frames) else { return }
        if !reportPlace {
          if let anchor = PagePlanner.anchorLine(for: place, in: lines),
            next.blockID == anchor.blockID,
            abs(next.fraction - anchor.fraction) < 0.051
          {
            reportPlace = true
          }
          return
        }
        if next != place {
          onPlace(next)
        }
      }
      .onAppear { pin(proxy) }
      .onChange(of: pinToken) { _, _ in pin(proxy) }
      .simultaneousGesture(
        DragGesture(minimumDistance: 8).onChanged { _ in
          reportPlace = true
        }
      )
      .simultaneousGesture(TapGesture().onEnded { toggleControls() })
    }
    .overlay(alignment: .bottom) {
      FontSizeControls(points: $pointsBinding, onAdjust: scheduleHide)
        .padding(.bottom, max(12, (viewHeight - column.maxY) / 2))
        .opacity(controlsVisible ? 1 : 0)
        .allowsHitTesting(controlsVisible)
        .accessibilityHidden(!controlsVisible)
    }
    .accessibilityAction(named: "Smaller") { step(by: -1) }
    .accessibilityAction(named: "Larger") { step(by: 1) }
    .background(.background)
  }

  private func pin(_ proxy: ScrollViewProxy) {
    reportPlace = false
    guard let id = PagePlanner.anchorLine(for: place, in: lines)?.id else { return }
    Task { @MainActor in
      proxy.scrollTo(id, anchor: .top)
    }
  }

  private func toggleControls() {
    setControlsVisible(!controlsVisible)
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

private struct LineFrameKey: PreferenceKey {
  static var defaultValue: [ViewportLine] = []

  static func reduce(value: inout [ViewportLine], nextValue: () -> [ViewportLine]) {
    value.append(contentsOf: nextValue())
  }
}
