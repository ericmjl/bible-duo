import Foundation

/// Page indices for a page-turn data source.
///
/// A spread steps by two pages and always starts on an even index. A single page, as on the
/// cover, steps by one. Either walk is nil past the first or last page.
public enum PageCatalog {
  public static func previousPage(before index: Int) -> Int? {
    let previous = index - 1
    guard previous >= 0 else { return nil }
    return previous
  }

  public static func nextPage(after index: Int, pageCount: Int) -> Int? {
    let next = index + 1
    guard next < pageCount else { return nil }
    return next
  }

  /// Even index of the spread that contains `page`.
  public static func spreadStart(containing page: Int) -> Int {
    let index = max(0, page)
    return index - index % 2
  }

  public static func nextSpreadStart(currentPage: Int, pageCount: Int) -> Int? {
    let start = spreadStart(containing: currentPage) + 2
    guard start < pageCount else { return nil }
    return start
  }

  public static func previousSpreadStart(currentPage: Int) -> Int? {
    let start = spreadStart(containing: currentPage) - 2
    guard start >= 0 else { return nil }
    return start
  }
}
