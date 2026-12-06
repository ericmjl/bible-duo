import Foundation

/// Tuning knobs for the page. Distances are points at `FontSize.defaultPoints` and scale with the font.
public enum PageMetrics {
  /// Outer margin of a spread page, away from the crease.
  public static let outerMargin = 36.0
  /// Gutter-side margin, before the crease-gap cap pulls it in.
  public static let innerMargin = 36.0
  /// Top and bottom margin of a page block.
  public static let verticalMargin = 32.0
  /// Side margin of the portrait column, and of stacked pages.
  public static let portraitSideMargin = 28.0
  /// Longest line, in em of the current font.
  public static let measureCapEm = 34.0
  /// Visual gap between the two text blocks, as a multiple of the outer margin.
  public static let maxCreaseGapMultiple = 2.0
  /// Extra space above the title on the opening page.
  public static let openingDrop = 44.0
  /// Space under the title before the first paragraph.
  public static let titleGap = 28.0
  /// Space between stacked title lines, such as "The Book of" and "Ruth".
  public static let headingGap = 8.0
  /// Space between paragraphs.
  public static let paragraphGap = 14.0
  /// Space between wrapped lines of one block.
  public static let lineGap = 2.0
  /// Room left under the last line so the text view does not clip the measured line.
  public static let layoutSlack = 4.0
  /// How long Smaller and Larger stay on screen after a tap.
  public static let controlsVisibleSeconds = 4.0
  /// Outer strip of a page that turns to the next or previous page. A tap inside it does not.
  public static let turnEdge = 72.0

  /// Scales a default-size distance to the current font.
  public static func at(_ base: Double, points: Double) -> Double {
    base * points / Double(FontSize.defaultPoints)
  }

  public static func measureCap(points: Double) -> Double {
    measureCapEm * points
  }
}
