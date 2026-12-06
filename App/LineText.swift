import BibleDuoCore
import SwiftUI

struct LineText: View {
  let line: LaidLine
  let points: Int
  var suppressGap = false

  var body: some View {
    let text =
      Text(line.text)
      .font(font)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.leading, line.indent)
      .padding(.top, suppressGap ? 0 : line.gapBefore)
      .textSelection(.enabled)
    if line.isHeading {
      text.accessibilityAddTraits(.isHeader)
    } else {
      text
    }
  }

  private var font: Font {
    let size = CGFloat(Double(points) * line.scale)
    let base = Font.system(size: size, design: .serif)
    if line.italic {
      return base.italic()
    }
    return base
  }
}
