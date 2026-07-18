//
//  IPagingView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// A classic nested-scrolling container with a collapsible header and pinned control.
///
/// The outer table view consumes vertical movement until the header is hidden;
/// the current list then scrolls beneath the pinned view. Choose
/// ``IPagingSmoothView`` when momentum should continue directly into the list.
///
/// ```swift
/// let paging = IPagingView(parentViewController: self) { make in
///     make.header(headerView, height: 200)
///     make.pin(IPagingTabBar(titles: ["关注", "推荐", "热榜"]), height: 44)
///     make.lists(listControllers)
/// }
/// ```
public final class IPagingView: UIView {

    // MARK: - 公开 API

    /// The currently settled page index.
    public var currentIndex: Int { container.currentIndex }

    /// Rebuilds the list generation while preserving header and pin configuration.
    ///
    /// Loaded lists are removed, controller containment is detached, and observed
    /// `scrollsToTop` values are restored before the current index is reloaded.
    public func reloadData() {
        restoreObservedScrollsToTop()
        attachedScrollViews.removeAll()
        observers.removeAll()
        container.reload()
        tableView.reloadData()
    }

    /// Scrolls to a page after clamping the requested index.
    ///
    /// Calling this method for an empty data source is a no-op.
    ///
    /// - Parameters:
    ///   - index: The requested page index.
    ///   - animated: Whether to animate the horizontal transition.
    public func scrollToList(at index: Int, animated: Bool) {
        guard let target = container.targetIndex(for: index) else { return }
        if animated {
            isTapScrolling = true
            pin?.pagingDidScroll(toProgress: CGFloat(target)) // 立即把 pin 设到目标，避免动画期间回拨闪动
        }
        container.scroll(toIndex: target, animated: animated)
    }

    // MARK: - 配置与子视图

    /// The immutable builder result used by this container.
    private let configurator = IPagingConfigurator()
    /// The horizontal container that owns lazy list pages.
    private let container = IPagingListContainerView()
    /// The helper that manages child containment for controller-backed lists.
    private let controllerHost: IPagingListControllerHost
    /// The outer table view that scrolls the header and pins the section header.
    private lazy var tableView = IPagingMainTableView(frame: .zero, style: .plain)

    /// The outer offset at which the header is hidden and the pin reaches the top edge.
    private var criticalPoint: CGFloat { configurator.headerHeight }

    // MARK: - 协调状态

    /// Scroll observers keyed by list scroll-view object identity.
    private var observers: [ObjectIdentifier: ListScrollObserver] = [:]
    /// Scroll-view identities that already have observation and restoration state.
    private var attachedScrollViews: Set<ObjectIdentifier> = []
    /// Caller-owned `scrollsToTop` values saved before the engine disables them.
    private var originalScrollsToTop: [ObjectIdentifier: Bool] = [:]
    /// A value indicating that user-driven horizontal paging is in progress.
    private var isHorizontalScrolling = false
    /// A value that suppresses intermediate pin progress during tab-driven animation.
    private var isTapScrolling = false
    /// A value that prevents applying the configured initial index more than once.
    private var didApplyDefaultIndex = false

    // MARK: - Init

    /// Creates a classic paging container for view-backed lists.
    ///
    /// Use the parent-controller initializer when any list is backed by a
    /// `UIViewController`.
    ///
    /// - Parameter configure: A closure that configures the header, pin, lists,
    ///   and initial page before setup begins.
    public init(configure: (IPagingConfigurator) -> Void) {
        self.controllerHost = IPagingListControllerHost()
        super.init(frame: .zero)
        configure(configurator)
        setup()
    }

    /// Creates a classic paging container with automatic list-controller containment.
    ///
    /// - Parameters:
    ///   - parentViewController: The controller that owns controller-backed lists.
    ///   - configure: A closure that configures the header, pin, lists, and initial page.
    public init(parentViewController: UIViewController, configure: (IPagingConfigurator) -> Void) {
        self.controllerHost = IPagingListControllerHost(parentViewController: parentViewController)
        super.init(frame: .zero)
        configure(configurator)
        setup()
    }

    /// Restores caller-owned `scrollsToTop` values when the container is released.
    deinit {
        MainActor.assumeIsolated {
            restoreObservedScrollsToTop()
        }
    }

    /// Unavailable because paging containers support programmatic construction only.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Setup

    /// Connects the horizontal container, outer table view, and optional pin.
    private func setup() {
        setupContainer()
        setupTableView()
        setupPin()
    }

    /// Installs list data and paging callbacks on the horizontal container.
    private func setupContainer() {
        container.controllerHost = controllerHost
        container.listCount = configurator.listCount
        if let provider = configurator.listProvider {
            container.listProvider = provider
        }
        container.onProgress = { [weak self] progress in
            guard let self else { return }
            if !self.isTapScrolling { self.pin?.pagingDidScroll(toProgress: progress) }
        }
        container.onListLoaded = { [weak self] _, list in
            self?.attachObserver(to: list.listScrollView())
        }
        container.willBeginDragging = { [weak self] in
            self?.isHorizontalScrolling = true
        }
        container.onIndexChanged = { [weak self] index in
            guard let self else { return }
            self.isHorizontalScrolling = false
            self.isTapScrolling = false
            self.pin?.pagingDidScroll(toProgress: CGFloat(index))
        }
    }

    /// Configures the outer table view and installs the optional header wrapper.
    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.backgroundColor = .clear
        tableView.bounces = true
        if #available(iOS 15.0, *) { tableView.sectionHeaderTopPadding = 0 }
        tableView.register(PagingContentCell.self, forCellReuseIdentifier: PagingContentCell.reuseID)
        addSubview(tableView)

        // header 作为 tableHeaderView。
        if let header = configurator.headerView {
            let wrapper = UIView(frame: CGRect(x: 0, y: 0, width: bounds.width, height: configurator.headerHeight))
            header.frame = wrapper.bounds
            header.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            wrapper.addSubview(header)
            tableView.tableHeaderView = wrapper
        }
    }

    /// The configured pin when it supports two-way paging synchronization.
    private var pin: (any IPagingPinView)? { configurator.pinView as? any IPagingPinView }

    /// Connects pin selection to nonanimated page selection and checks tab count.
    private func setupPin() {
        if let pinView = pin {
            pinView.onPagingSelect = { [weak self] index in
                self?.scrollToList(at: index, animated: false)
            }
        }
        assertPinCountMatchesListCountIfNeeded()
    }

    /// Reports a debug assertion when a built-in tab bar and list count disagree.
    private func assertPinCountMatchesListCountIfNeeded() {
        guard let tabBar = configurator.pinView as? IPagingTabBar else { return }
        let listCount = configurator.listCount()
        assert(listCount == 0 || tabBar.itemCount == listCount,
               "IPagingTabBar titles count (\(tabBar.itemCount)) should match list count (\(listCount)).")
    }

    // MARK: - Layout

    /// Sizes the outer table, keeps the header width current, and applies initial selection.
    public override func layoutSubviews() {
        super.layoutSubviews()
        tableView.frame = bounds

        // header 宽度跟随。
        if let headerWrapper = tableView.tableHeaderView,
           headerWrapper.frame.width != bounds.width {
            headerWrapper.frame = CGRect(x: 0, y: 0, width: bounds.width, height: configurator.headerHeight)
            tableView.tableHeaderView = headerWrapper // 触发重新布局
        }

        // 行高依赖 bounds.height，尺寸变化时刷新行高（不重建 cell，保留列表状态）。
        tableView.beginUpdates()
        tableView.endUpdates()

        applyDefaultIndexIfNeeded()
    }

    /// Applies the configured initial page after the container obtains a nonzero width.
    private func applyDefaultIndexIfNeeded() {
        guard !didApplyDefaultIndex, bounds.width > 0, configurator.listCount() > 0 else { return }
        didApplyDefaultIndex = true
        container.scroll(toIndex: configurator.defaultSelectedIndex, animated: false)
    }

    // MARK: - 列表滚动观察

    /// Starts observing one list scroll view and disables its status-bar scroll action.
    ///
    /// - Parameter scrollView: The stable vertical scroll view returned by a list.
    private func attachObserver(to scrollView: UIScrollView) {
        let id = ObjectIdentifier(scrollView)
        guard !attachedScrollViews.contains(id) else { return }
        attachedScrollViews.insert(id)
        originalScrollsToTop[id] = scrollView.scrollsToTop
        scrollView.scrollsToTop = false
        observers[id] = ListScrollObserver(scrollView: scrollView) { [weak self, weak scrollView] _, _ in
            guard let self, let scrollView else { return }
            self.listViewDidScroll(scrollView)
        }
    }

    /// Invalidates list observers and restores their original `scrollsToTop` values.
    private func restoreObservedScrollsToTop() {
        for (id, observer) in observers {
            if let scrollView = observer.scrollView,
               let scrollsToTop = originalScrollsToTop[id] {
                scrollView.scrollsToTop = scrollsToTop
            }
            observer.invalidate()
        }
        originalScrollsToTop.removeAll()
    }

    /// Returns a list's resting top offset after adjusted content inset.
    ///
    /// - Parameter scrollView: The list scroll view to measure.
    /// - Returns: The content offset representing the list's top edge.
    private func listTop(_ scrollView: UIScrollView) -> CGFloat {
        -scrollView.adjustedContentInset.top
    }

    // MARK: - 嵌套滚动协调
    //
    // 不变式：要么 (主表未到临界 ∧ 当前列表锁顶)，要么 (主表锁在临界 ∧ 当前列表自由滚动)。
    // 两个 didScroll 各自夹紧不该移动的一方，二者收敛到上述稳定态，从而不产生跳变。

    /// Clamps the outer table according to the current list's scroll position.
    private func mainTableViewDidScroll() {
        guard !isHorizontalScrolling else { return }
        let currentList = container.currentList()?.listScrollView()
        // 当前列表不在顶部时，主表保持锁在临界点，禁止下移露出 header。
        if let currentList, currentList.contentOffset.y > listTop(currentList) {
            tableView.contentOffset.y = criticalPoint
        }
        // 主表不得越过临界点。
        if tableView.contentOffset.y >= criticalPoint {
            tableView.contentOffset.y = criticalPoint
        }
    }

    /// Clamps a list while the header remains visible or while the list is not current.
    ///
    /// - Parameter scrollView: The list scroll view whose offset changed.
    private func listViewDidScroll(_ scrollView: UIScrollView) {
        guard !isHorizontalScrolling else { return }
        // 非当前列表（相邻预加载页）始终锁顶，避免它擅自滚动。
        guard scrollView === container.currentList()?.listScrollView() else {
            scrollView.contentOffset.y = listTop(scrollView)
            return
        }
        // header 仍可见时，当前列表锁顶，把竖向滚动让给主表。
        if tableView.contentOffset.y < criticalPoint {
            scrollView.contentOffset.y = listTop(scrollView)
        }
    }
}

// MARK: - UITableViewDataSource / Delegate

/// Table-view data-source and delegate behavior for the classic engine.
extension IPagingView: UITableViewDataSource, UITableViewDelegate {

    /// Returns the single section that owns the pin header and paging-content row.
    ///
    /// - Parameter tableView: The outer paging table view.
    /// - Returns: Always `1`.
    public func numberOfSections(in tableView: UITableView) -> Int { 1 }

    /// Returns the single row that hosts the horizontal list container.
    ///
    /// - Parameters:
    ///   - tableView: The outer paging table view.
    ///   - section: The requested section index.
    /// - Returns: Always `1`.
    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 1 }

    /// Calculates the content-row height below the pinned view.
    ///
    /// - Parameters:
    ///   - tableView: The outer paging table view.
    ///   - indexPath: The paging-content row index path.
    /// - Returns: The nonnegative viewport height minus the pin height.
    public func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        max(0, tableView.bounds.height - configurator.pinHeight)
    }

    /// Returns the cell that installs the horizontal list container.
    ///
    /// - Parameters:
    ///   - tableView: The outer paging table view.
    ///   - indexPath: The paging-content row index path.
    /// - Returns: A reusable cell containing the horizontal container.
    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PagingContentCell.reuseID, for: indexPath) as! PagingContentCell
        cell.install(container)
        return cell
    }

    /// Returns the configured pin as the single section header.
    ///
    /// - Parameters:
    ///   - tableView: The outer paging table view.
    ///   - section: The requested section index.
    /// - Returns: The configured pin view, or `nil`.
    public func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        configurator.pinView
    }

    /// Returns the configured pin height.
    ///
    /// - Parameters:
    ///   - tableView: The outer paging table view.
    ///   - section: The requested section index.
    /// - Returns: The nonnegative pin height in points.
    public func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        configurator.pinHeight
    }

    /// Suppresses visible footer spacing beneath the paging content.
    ///
    /// - Parameters:
    ///   - tableView: The outer paging table view.
    ///   - section: The requested section index.
    /// - Returns: The least positive nonzero scalar.
    public func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        .leastNonzeroMagnitude
    }

    /// Coordinates outer scrolling when the main table's content offset changes.
    ///
    /// - Parameter scrollView: The scroll view that emitted the delegate callback.
    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        // 仅响应主表自身的滚动。
        guard scrollView === tableView else { return }
        mainTableViewDidScroll()
    }
}

// MARK: - 内容承载 Cell

/// A reusable table cell that constrains the horizontal list container to its content view.
private final class PagingContentCell: UITableViewCell {
    /// The stable reuse identifier used by the outer table view.
    static let reuseID = "IPagingView.PagingContentCell"

    /// Creates an unselected, transparent paging-content cell.
    ///
    /// - Parameters:
    ///   - style: The UIKit cell style.
    ///   - reuseIdentifier: The cell's reuse identifier.
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
    }

    /// Unavailable because the cell supports programmatic construction only.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Installs a container once and constrains it to every content-view edge.
    ///
    /// - Parameter container: The horizontal paging container to install.
    func install(_ container: UIView) {
        guard container.superview !== contentView else { return }
        container.removeFromSuperview()
        container.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(container)
        NSLayoutConstraint.activate([
            container.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            container.topAnchor.constraint(equalTo: contentView.topAnchor),
            container.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])
    }
}
#endif
