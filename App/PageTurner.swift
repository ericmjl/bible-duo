import BibleDuoCore
import SwiftUI
import UIKit

enum PageTurnStyle: Hashable {
  case curlSpread
  case slideSpread
  case slideStacked
  case curlSingle
  case slideSingle

  fileprivate var transition: UIPageViewController.TransitionStyle {
    switch self {
    case .curlSpread, .curlSingle:
      .pageCurl
    case .slideSpread, .slideStacked, .slideSingle:
      .scroll
    }
  }

  fileprivate var navigation: UIPageViewController.NavigationOrientation {
    self == .slideStacked ? .vertical : .horizontal
  }

  fileprivate var options: [UIPageViewController.OptionsKey: Any]? {
    switch self {
    case .curlSpread:
      [.spineLocation: NSNumber(value: UIPageViewController.SpineLocation.mid.rawValue)]
    case .curlSingle:
      [.spineLocation: NSNumber(value: UIPageViewController.SpineLocation.min.rawValue)]
    case .slideSpread, .slideStacked, .slideSingle:
      nil
    }
  }

  fileprivate var spreads: Bool {
    switch self {
    case .curlSpread, .slideSpread, .slideStacked:
      true
    case .curlSingle, .slideSingle:
      false
    }
  }
}

struct TurnColumn: Identifiable {
  var id: String
  var lines: [LaidLine]
  var box: ViewBox
  var openingRows: Int
}

struct TurnPage: Identifiable {
  var index: Int
  var columns: [TurnColumn]
  var id: Int { index }
}

struct LeafBoard: View {
  var columns: [TurnColumn]
  var points: Int
  var rowHeight: Double

  var body: some View {
    ZStack(alignment: .topLeading) {
      ForEach(columns) { column in
        LeafColumn(column: column, points: points, rowHeight: rowHeight)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(.background)
  }
}

private struct LeafColumn: View {
  var column: TurnColumn
  var points: Int
  var rowHeight: Double

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Color.clear.frame(height: CGFloat(column.box.y))
      HStack(alignment: .top, spacing: 0) {
        Color.clear.frame(width: CGFloat(column.box.x))
        lines
          .frame(
            width: CGFloat(column.box.width),
            height: CGFloat(column.box.height),
            alignment: .topLeading
          )
        Spacer(minLength: 0)
      }
      Spacer(minLength: 0)
    }
  }

  private var lines: some View {
    VStack(alignment: .leading, spacing: 0) {
      if column.openingRows > 0 {
        Color.clear.frame(height: CGFloat(Double(column.openingRows) * rowHeight))
      }
      ForEach(Array(column.lines.enumerated()), id: \.element.id) { index, line in
        LineText(line: line, points: points, suppressGap: true)
          .frame(maxWidth: .infinity, alignment: .leading)
          .frame(
            height: CGFloat(rowHeight) * CGFloat(rowCount(line, first: index == 0)),
            alignment: .bottom
          )
          .clipped()
      }
      Spacer(minLength: 0)
    }
  }

  private func rowCount(_ line: LaidLine, first: Bool) -> Int {
    BaselineGrid.lineRows(
      height: line.height,
      gapBefore: line.gapBefore,
      isFirstOnPage: first,
      rowHeight: rowHeight
    )
  }
}

struct PageTurner: UIViewControllerRepresentable {
  var pages: [TurnPage]
  var pageCount: Int
  var style: PageTurnStyle
  var pageIndex: Int
  var points: Int
  var rowHeight: Double
  var onPage: (Int) -> Void
  var onToggleControls: () -> Void

  func makeCoordinator() -> PageTurnCoordinator {
    PageTurnCoordinator()
  }

  func makeUIViewController(context: Context) -> UIPageViewController {
    let controller = UIPageViewController(
      transitionStyle: style.transition,
      navigationOrientation: style.navigation,
      options: style.options
    )
    controller.isDoubleSided = style == .curlSpread
    controller.dataSource = context.coordinator
    controller.delegate = context.coordinator
    controller.view.backgroundColor = .systemBackground
    context.coordinator.attach(controller)
    context.coordinator.apply(self)
    context.coordinator.show(
      start: context.coordinator.aligned(pageIndex), animated: false, direction: .forward)
    context.coordinator.installTap()
    return controller
  }

  func updateUIViewController(_ controller: UIPageViewController, context: Context) {
    let token = layoutToken
    let layoutChanged = token != context.coordinator.token
    let previous = context.coordinator.token
    context.coordinator.onPage = onPage
    context.coordinator.onToggleControls = onToggleControls
    context.coordinator.apply(self)
    context.coordinator.installTap()
    if context.coordinator.turning {
      context.coordinator.token = previous
      return
    }
    let start = context.coordinator.aligned(pageIndex)
    let shown = context.coordinator.aligned(context.coordinator.visibleStart)
    guard layoutChanged || start != shown else { return }
    let forward = start >= shown
    context.coordinator.show(
      start: start,
      animated: !layoutChanged && context.coordinator.visibleStart >= 0,
      direction: forward ? .forward : .reverse
    )
  }

  private var layoutToken: String {
    let width = pages.first?.columns.first.map { Int($0.box.width) } ?? 0
    return "\(points)-\(style)-\(pageCount)-\(width)"
  }
}

final class PageTurnCoordinator: NSObject, UIPageViewControllerDataSource,
  UIPageViewControllerDelegate
{
  var onPage: (Int) -> Void = { _ in }
  var onToggleControls: () -> Void = {}
  var pages: [TurnPage] = []
  var pageCount = 0
  var style: PageTurnStyle = .slideSingle
  var points = FontSize.defaultPoints
  var rowHeight = 1.0
  var token = ""
  var visibleStart = -1
  var turning = false

  private weak var controller: UIPageViewController?
  private var tap: UITapGestureRecognizer?

  func attach(_ controller: UIPageViewController) {
    self.controller = controller
  }

  func apply(_ turner: PageTurner) {
    pages = turner.pages
    pageCount = turner.pageCount
    style = turner.style
    points = turner.points
    rowHeight = turner.rowHeight
    let width = turner.pages.first?.columns.first.map { Int($0.box.width) } ?? 0
    token = "\(turner.points)-\(turner.style)-\(turner.pageCount)-\(width)"
  }

  func aligned(_ index: Int) -> Int {
    guard pageCount > 0 else { return 0 }
    let clamped = min(max(0, index), pageCount - 1)
    return style.spreads ? PageCatalog.spreadStart(containing: clamped) : clamped
  }

  func show(start: Int, animated: Bool, direction: UIPageViewController.NavigationDirection) {
    guard let controller else { return }
    let controllers = viewControllers(startingAt: start)
    guard !controllers.isEmpty else { return }
    visibleStart = start
    controller.setViewControllers(controllers, direction: direction, animated: animated)
  }

  func installTap() {
    guard let view = controller?.view else { return }
    if tap == nil {
      let recognizer = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
      view.addGestureRecognizer(recognizer)
      tap = recognizer
    }
    for gesture in view.gestureRecognizers ?? [] {
      if let existing = gesture as? UITapGestureRecognizer, existing !== tap {
        existing.isEnabled = false
      }
    }
  }

  func pageViewController(
    _ pageViewController: UIPageViewController,
    viewControllerBefore viewController: UIViewController
  ) -> UIViewController? {
    neighbor(of: viewController, forward: false)
  }

  func pageViewController(
    _ pageViewController: UIPageViewController,
    viewControllerAfter viewController: UIViewController
  ) -> UIViewController? {
    neighbor(of: viewController, forward: true)
  }

  func pageViewController(
    _ pageViewController: UIPageViewController,
    willTransitionTo pendingViewControllers: [UIViewController]
  ) {
    turning = true
  }

  func pageViewController(
    _ pageViewController: UIPageViewController,
    didFinishAnimating finished: Bool,
    previousViewControllers: [UIViewController],
    transitionCompleted completed: Bool
  ) {
    turning = false
    guard completed else { return }
    guard let start = lowestRealIndex(in: pageViewController) else { return }
    visibleStart = start
    onPage(start)
  }

  @objc private func tapped(_ gesture: UITapGestureRecognizer) {
    handleTap(gesture)
  }

  private func handleTap(_ gesture: UITapGestureRecognizer) {
    guard let view = gesture.view else { return }
    let point = gesture.location(in: view)
    let bounds = view.bounds
    if style == .slideStacked {
      let edge = min(PageMetrics.turnEdge, bounds.height * 0.22)
      if point.y < edge {
        step(forward: false)
      } else if point.y > bounds.height - edge {
        step(forward: true)
      } else {
        onToggleControls()
      }
      return
    }
    let edge = min(PageMetrics.turnEdge, bounds.width * 0.22)
    if point.x < edge {
      step(forward: false)
    } else if point.x > bounds.width - edge {
      step(forward: true)
    } else {
      onToggleControls()
    }
  }

  private func step(forward: Bool) {
    let next = forward ? forwardIndex(from: visibleStart) : backwardIndex(from: visibleStart)
    guard let next else { return }
    show(start: next, animated: true, direction: forward ? .forward : .reverse)
    onPage(next)
  }

  private func neighbor(of viewController: UIViewController, forward: Bool) -> UIViewController? {
    guard let host = viewController as? LeafHost else { return nil }
    // A curl asks for the adjacent page. A slide's controller is one spread, so it steps by two.
    let next: Int?
    if style == .curlSpread {
      next =
        forward
        ? PageCatalog.nextPage(after: host.index, pageCount: pageCount)
        : PageCatalog.previousPage(before: host.index)
    } else if forward {
      next = forwardIndex(from: host.index)
    } else {
      next = backwardIndex(from: host.index)
    }
    guard let next, let page = pages.first(where: { $0.index == next }) else { return nil }
    return LeafHost(index: page.index, board: board(page))
  }

  private func forwardIndex(from index: Int) -> Int? {
    if style.spreads {
      return PageCatalog.nextSpreadStart(currentPage: index, pageCount: pageCount)
    }
    return PageCatalog.nextPage(after: index, pageCount: pageCount)
  }

  private func backwardIndex(from index: Int) -> Int? {
    if style.spreads {
      return PageCatalog.previousSpreadStart(currentPage: index)
    }
    return PageCatalog.previousPage(before: index)
  }

  private func viewControllers(startingAt start: Int) -> [UIViewController] {
    guard let page = pages.first(where: { $0.index == start }) else { return [] }
    if style != .curlSpread {
      return [LeafHost(index: page.index, board: board(page))]
    }
    let rightIndex = start + 1
    let right: UIViewController
    if let next = pages.first(where: { $0.index == rightIndex }) {
      right = LeafHost(index: next.index, board: board(next))
    } else {
      right = LeafHost(
        index: rightIndex, board: LeafBoard(columns: [], points: points, rowHeight: rowHeight))
    }
    return [LeafHost(index: page.index, board: board(page)), right]
  }

  private func board(_ page: TurnPage) -> LeafBoard {
    LeafBoard(columns: page.columns, points: points, rowHeight: rowHeight)
  }

  private func lowestRealIndex(in controller: UIPageViewController) -> Int? {
    let indexes = (controller.viewControllers ?? []).compactMap { $0 as? LeafHost }.map(\.index)
    return indexes.filter { $0 < pageCount }.min()
  }
}

private final class LeafHost: UIViewController {
  let index: Int
  private let hosting: UIHostingController<LeafBoard>

  init(index: Int, board: LeafBoard) {
    self.index = index
    self.hosting = UIHostingController(rootView: board)
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    hosting.safeAreaRegions = []
    hosting.view.backgroundColor = .systemBackground
    hosting.view.isOpaque = true
    addChild(hosting)
    hosting.view.frame = view.bounds
    hosting.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(hosting.view)
    hosting.didMove(toParent: self)
  }
}
