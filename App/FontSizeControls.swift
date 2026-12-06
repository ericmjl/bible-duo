import BibleDuoCore
import SwiftUI

/// A temporary, low-contrast font control. No bar and no divider.
struct FontSizeControls: View {
  @Binding var points: Int
  var showsSmaller = true
  var showsLarger = true
  var onAdjust: () -> Void = {}

  private var fontSize: FontSize {
    FontSize(points: points)
  }

  var body: some View {
    HStack(spacing: showsSmaller && showsLarger ? 36 : 0) {
      if showsSmaller {
        Button("Smaller") {
          points = fontSize.smaller().points
          onAdjust()
        }
        .disabled(!fontSize.canShrink)
      }
      if showsLarger {
        Button("Larger") {
          points = fontSize.larger().points
          onAdjust()
        }
        .disabled(!fontSize.canGrow)
      }
    }
    .buttonStyle(.plain)
    .font(.system(size: 15, design: .serif))
    .foregroundStyle(.secondary)
    .padding(.horizontal, 14)
    .padding(.vertical, 6)
  }
}
