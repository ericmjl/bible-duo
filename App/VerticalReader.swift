import BibleDuoCore
import SwiftUI

struct VerticalReader: View {
  let lines: [LaidLine]
  let column: ViewBox
  let safeTop: Double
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
        // Continuous inertial scroll. Nothing here pages or snaps.
        LazyVStack(alignment: .leading, spacing: 0) {
          Color.clear
            .frame(height: topPadding)
            .id(Self.topID)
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
        .padding(.bottom, max(0, viewHeight - column.maxY))
        .frame(width: column.width, alignment: .leading)
        .padding(.leading, column.x)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .contentMargins(.top, CGFloat(max(0, safeTop)), for: .scrollContent)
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

  private static let topID = "reader-top"

  private var topPadding: CGFloat {
    let margin = max(0, column.y - safeTop)
    let drop = PageMetrics.at(PageMetrics.openingDrop, points: Double(points))
    return CGFloat(margin + drop)
  }

  private func pin(_ proxy: ScrollViewProxy) {
    reportPlace = false
    let anchor = PagePlanner.anchorLine(for: place, in: lines)?.id
    let opening = lines.first?.id
    Task { @MainActor in
      if anchor == nil || anchor == opening {
        proxy.scrollTo(Self.topID, anchor: .top)
        reportPlace = true
      } else if let anchor {
        proxy.scrollTo(anchor, anchor: .top)
      }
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
