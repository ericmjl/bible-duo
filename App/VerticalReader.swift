import BibleDuoCore
import SwiftUI

struct VerticalReader: View {
  let lines: [LaidLine]
  let place: ReadingPlace
  let bookID: String
  let points: Int
  @Binding var pointsBinding: Int
  let pinToken: String
  var onPlace: (ReadingPlace) -> Void

  @State private var reportPlace = false

  var body: some View {
    VStack(spacing: 0) {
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
          .padding(.horizontal, 22)
          .padding(.top, 28)
          .padding(.bottom, 20)
          .frame(maxWidth: 640, alignment: .leading)
          .frame(maxWidth: .infinity)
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
      }
      FontSizeBar(points: $pointsBinding)
    }
    .background(.background)
  }

  private func pin(_ proxy: ScrollViewProxy) {
    reportPlace = false
    guard let id = PagePlanner.anchorLine(for: place, in: lines)?.id else { return }
    Task { @MainActor in
      proxy.scrollTo(id, anchor: .top)
    }
  }
}

private struct LineFrameKey: PreferenceKey {
  static var defaultValue: [ViewportLine] = []

  static func reduce(value: inout [ViewportLine], nextValue: () -> [ViewportLine]) {
    value.append(contentsOf: nextValue())
  }
}
