import BibleDuoCore
import SwiftUI

struct FontSizeBar: View {
  static let reservedHeight: CGFloat = 48

  @Binding var points: Int

  private var fontSize: FontSize {
    FontSize(points: points)
  }

  var body: some View {
    VStack(spacing: 0) {
      Divider()
      HStack {
        Button("Smaller") {
          points = fontSize.smaller().points
        }
        .disabled(!fontSize.canShrink)
        Spacer()
        Button("Larger") {
          points = fontSize.larger().points
        }
        .disabled(!fontSize.canGrow)
      }
      .buttonStyle(.plain)
      .font(.system(size: 17, design: .serif))
      .foregroundStyle(.primary)
      .padding(.horizontal, 22)
      .padding(.vertical, 12)
    }
    .frame(height: Self.reservedHeight)
    .background(.background)
  }
}
