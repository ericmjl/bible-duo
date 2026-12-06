import BibleDuoCore
import CoreText
import UIKit

/// Measures the system serif with Core Text so page breaks follow the font on screen.
struct SerifMeasure: LineMeasuring {
  var points: CGFloat

  func font(scale: Double) -> UIFont {
    let size = max(1, points * CGFloat(scale))
    let base = UIFont.systemFont(ofSize: size)
    guard let descriptor = base.fontDescriptor.withDesign(.serif) else {
      return base
    }
    return UIFont(descriptor: descriptor, size: size)
  }

  func width(of text: String, scale: Double) -> Double {
    let attributed = NSAttributedString(string: text, attributes: [.font: font(scale: scale)])
    let line = CTLineCreateWithAttributedString(attributed as CFAttributedString)
    return Double(CTLineGetTypographicBounds(line, nil, nil, nil))
  }

  func lineHeight(scale: Double) -> Double {
    Double(font(scale: scale).lineHeight)
  }
}
