public enum PoetryIndent {
  public static let pointsPerLevel = 16.0

  public static func leading(indent: Int) -> Double {
    Double(max(0, indent)) * pointsPerLevel
  }
}
