import BibleDuoCore
import SwiftUI

@main
struct BibleDuoApp: App {
  var body: some Scene {
    WindowGroup {
      RootView()
    }
  }
}

private struct RootView: View {
  private let book: Book?

  init() {
    book = try? BundledBook.load(resource: "RUT")
  }

  var body: some View {
    if let book {
      ReadingView(book: book)
    } else {
      Text("Unable to open Ruth.")
        .font(.system(size: 20, design: .serif))
        .padding(24)
    }
  }
}
