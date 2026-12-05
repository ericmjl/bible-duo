import BibleDuoCore
import SwiftUI

struct BlockText: View {
  let block: Block
  let points: Int

  var body: some View {
    switch block.kind {
    case .heading:
      heading
    case .poetry:
      poetry
    case .paragraph:
      prose(italic: false, extraLeading: 0)
    case .speaker:
      prose(italic: true, extraLeading: 0)
    case .list:
      prose(italic: false, extraLeading: 12)
    }
  }

  private var bodyFont: Font {
    .system(size: CGFloat(points), design: .serif)
  }

  private var headingScale: CGFloat {
    switch block.level {
    case 1:
      1.45
    case 3:
      1
    default:
      1.15
    }
  }

  @ViewBuilder
  private var heading: some View {
    if let text = block.visibleText.first {
      Text(text)
        .font(headingFont)
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
        .accessibilityAddTraits(.isHeader)
    }
  }

  private var headingFont: Font {
    let font = Font.system(size: CGFloat(points) * headingScale, design: .serif)
    if block.level == 3 {
      return font.italic()
    }
    return font
  }

  private var poetry: some View {
    let lines = block.lines ?? []
    return VStack(alignment: .leading, spacing: 3) {
      ForEach(lines.indices, id: \.self) { index in
        let line = lines[index]
        if !line.text.isEmpty {
          Text(line.text)
            .font(bodyFont)
            .lineSpacing(2)
            .padding(.leading, CGFloat(PoetryIndent.leading(indent: line.indent)))
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
      }
    }
  }

  @ViewBuilder
  private func prose(italic: Bool, extraLeading: CGFloat) -> some View {
    if let text = block.visibleText.first {
      Text(text)
        .font(italic ? bodyFont.italic() : bodyFont)
        .lineSpacing(6)
        .padding(.leading, extraLeading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }
  }
}
