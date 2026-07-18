//
//  IPagingSmoothView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// A continuous nested-scrolling container with a collapsible floating header and pin.
///
/// Each list reserves header and pin space in its own content inset. A floating
/// header container follows the current list's offset, allowing one uninterrupted
/// fling from the header into list content.
///
/// ```swift
/// let paging = IPagingSmoothView(parentViewController: self) { make in
///     make.header(headerView, height: 200)
///     make.pin(IPagingTabBar(titles: ["关注", "推荐", "热榜"]), height: 44)
///     make.lists(listControllers)
/// }
/// ```
public final class IPagingSmoothView: UIView {

    // MARK: - 公开 API

    /// The currently settled page index.
    public var currentIndex: Int { container.currentIndex }

    /// Rebuilds the list generation while preserving header and pin configuration.
    ///
    /// Prepared list insets, indicator insets, adjustment behavior, and
    /// `scrollsToTop` values are restored before old lists are discarded.
    public func reloadData() {
        restorePreparedLists()
        attachedScrollViews.removeAll()
        observers.removeAll()
        container.reload()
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
    /// The floating overlay that stacks the header above the pin.
    private let headerContainer = UIView()

    /// The configured nonnegative header height in points.
    private var headerHeight: CGFloat { configurator.headerHeight }
    /// The configured nonnegative pin height in points.
    private var pinHeight: CGFloat { configurator.pinHeight }
    /// The total top space reserved in each list for the header and pin.
    private var totalTop: CGFloat { headerHeight + pinHeight }

    // MARK: - 协调状态

    /// Scroll observers keyed by list scroll-view object identity.
    private var observers: [ObjectIdentifier: ListScrollObserver] = [:]
    /// Scroll-view identities already prepared for smooth coordination.
    private var attachedScrollViews: Set<ObjectIdentifier> = []
    /// Caller-owned scroll state captured before smooth preparation.
    private var originalScrollStates: [ObjectIdentifier: ListScrollState] = [:]
    /// The hidden header distance, clamped to `0...headerHeight`.
    private var headerScrolled: CGFloat = 0
    /// A value that suppresses intermediate pin progress during tab-driven animation.
    private var isTapScrolling = false
    /// A value that prevents applying the configured initial index more than once.
    private var didApplyDefaultIndex = false

    // MARK: - Init

    /// Creates a smooth paging container for view-backed lists.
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

    /// Creates a smooth paging container with automatic list-controller containment.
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

    /// Unavailable because paging containers support programmatic construction only.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Setup

    /// Connects the list container, prepares lists, builds the header overlay, and wires the pin.
    private func setup() {
        clipsToBounds = true // 裁剪滚出顶部的 header，避免溢出到分页视图之外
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
            self?.prepareList(list.listScrollView())
        }
        container.onIndexChanged = { [weak self] index in
            guard let self else { return }
            self.isTapScrolling = false
            self.pin?.pagingDidScroll(toProgress: CGFloat(index))
            self.updateLoadedListsScrollsToTop()
        }
        addSubview(container)

        // header 容器：header 在上、pin 在下。
        if let header = configurator.headerView {
            headerContainer.addSubview(header)
        }
        if let pinView = configurator.pinView {
            headerContainer.addSubview(pinView)
        }
        addSubview(headerContainer)

        if let pinView = pin {
            pinView.onPagingSelect = { [weak self] index in
                self?.scrollToList(at: index, animated: false)
            }
        }
        assertPinCountMatchesListCountIfNeeded()
    }

    /// The configured pin when it supports two-way paging synchronization.
    private var pin: (any IPagingPinView)? { configurator.pinView as? any IPagingPinView }

    /// Restores every caller-owned list scroll state when the container is released.
    deinit {
        MainActor.assumeIsolated {
            restorePreparedLists()
        }
    }

    // MARK: - Layout

    /// Sizes the page container and header overlay, then applies initial selection.
    public override func layoutSubviews() {
        super.layoutSubviews()
        container.frame = bounds
        configurator.headerView?.frame = CGRect(x: 0, y: 0, width: bounds.width, height: headerHeight)
        configurator.pinView?.frame = CGRect(x: 0, y: headerHeight, width: bounds.width, height: pinHeight)
        layoutHeaderContainer()
        applyDefaultIndexIfNeeded()
    }

    /// Applies the configured initial page after the container obtains a nonzero width.
    private func applyDefaultIndexIfNeeded() {
        guard !didApplyDefaultIndex, bounds.width > 0, configurator.listCount() > 0 else { return }
        didApplyDefaultIndex = true
        container.scroll(toIndex: configurator.defaultSelectedIndex, animated: false)
    }

    // MARK: - 列表准备

    /// Captures and adjusts one list's scroll state for floating-header coordination.
    ///
    /// Repeated calls for the same scroll-view identity do not overwrite the
    /// original state or install a duplicate observer.
    ///
    /// - Parameter scrollView: The stable vertical scroll view returned by a list.
    private func prepareList(_ scrollView: UIScrollView) {
        let id = ObjectIdentifier(scrollView)
        if originalScrollStates[id] == nil {
            originalScrollStates[id] = ListScrollState(scrollView)
        }
        let originalTop = originalScrollStates[id]?.contentInset.top ?? 0
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.contentInset.top = originalTop + totalTop
        scrollView.verticalScrollIndicatorInsets.top = (originalScrollStates[id]?.verticalScrollIndicatorInsets.top ?? 0) + totalTop
        // 让新列表与当前 header 状态对齐，避免切页时 header 跳变。
        scrollView.contentOffset.y = restingOffsetY(for: scrollView)

        guard !attachedScrollViews.contains(id) else { return }
        attachedScrollViews.insert(id)
        updateLoadedListsScrollsToTop()
        observers[id] = ListScrollObserver(scrollView: scrollView) { [weak self, weak scrollView] _, _ in
            guard let self, let scrollView else { return }
            self.smoothListDidScroll(scrollView)
        }
    }

    /// Calculates the list offset matching the current hidden-header distance.
    ///
    /// - Parameter scrollView: The prepared list scroll view.
    /// - Returns: The coordinated resting vertical content offset.
    private func restingOffsetY(for scrollView: UIScrollView) -> CGFloat {
        -(originalTopInset(for: scrollView) + totalTop) + headerScrolled
    }

    /// Calculates the list offset at which the header is fully hidden.
    ///
    /// - Parameter scrollView: The prepared list scroll view.
    /// - Returns: The vertical offset where the pin reaches the top edge.
    private func criticalOffsetY(for scrollView: UIScrollView) -> CGFloat {
        -(originalTopInset(for: scrollView) + totalTop) + headerHeight
    }

    // MARK: - 滚动联动

    /// Updates the floating header and synchronizes neighboring loaded lists.
    ///
    /// Only the current list drives header state. Neighbor lists are aligned to
    /// prevent header jumps when horizontal selection changes.
    ///
    /// - Parameter scrollView: The list scroll view whose offset changed.
    private func smoothListDidScroll(_ scrollView: UIScrollView) {
        // 仅当前列表驱动 header；其余列表的 offset 变化由本方法同步而来，忽略其回调。
        guard scrollView === container.currentList()?.listScrollView() else { return }

        let scrolled = scrollView.contentOffset.y + originalTopInset(for: scrollView) + totalTop
        headerScrolled = PagingMath.clamp(scrolled, 0, headerHeight)
        layoutHeaderContainer()

        // 同步其它已加载列表，保证切页时 header 连续。
        container.forEachLoadedList { [weak self] _, list in
            guard let self else { return }
            let other = list.listScrollView()
            guard other !== scrollView else { return }
            if headerScrolled < headerHeight {
                // header 还在部分显示：所有列表显示相同的 header 量。
                if other.contentOffset.y != self.restingOffsetY(for: other) {
                    other.contentOffset.y = self.restingOffsetY(for: other)
                }
            } else {
                // 已贴顶：仅把还停在 header 区的列表推到临界，不打扰已深滚的列表。
                if other.contentOffset.y < self.criticalOffsetY(for: other) {
                    other.contentOffset.y = self.criticalOffsetY(for: other)
                }
            }
        }
    }

    /// Positions the floating header overlay from the hidden-header distance.
    private func layoutHeaderContainer() {
        headerContainer.frame = CGRect(x: 0, y: -headerScrolled, width: bounds.width, height: totalTop)
    }

    /// Returns the caller-owned top content inset captured before preparation.
    ///
    /// - Parameter scrollView: The prepared list scroll view.
    /// - Returns: The original top inset, or `0` when no state is available.
    private func originalTopInset(for scrollView: UIScrollView) -> CGFloat {
        originalScrollStates[ObjectIdentifier(scrollView)]?.contentInset.top ?? 0
    }

    /// Enables status-bar scroll-to-top only on the currently selected loaded list.
    private func updateLoadedListsScrollsToTop() {
        container.forEachLoadedList { [weak self] _, list in
            guard let self else { return }
            let scrollView = list.listScrollView()
            scrollView.scrollsToTop = (scrollView === self.container.currentList()?.listScrollView())
        }
    }

    /// Invalidates observers and restores all caller-owned scroll-view values.
    private func restorePreparedLists() {
        for (_, observer) in observers {
            observer.invalidate()
        }
        for (_, state) in originalScrollStates {
            guard let scrollView = state.scrollView else { continue }
            state.restore(to: scrollView)
        }
        originalScrollStates.removeAll()
    }

    /// Reports a debug assertion when a built-in tab bar and list count disagree.
    private func assertPinCountMatchesListCountIfNeeded() {
        guard let tabBar = configurator.pinView as? IPagingTabBar else { return }
        let listCount = configurator.listCount()
        assert(listCount == 0 || tabBar.itemCount == listCount,
               "IPagingTabBar titles count (\(tabBar.itemCount)) should match list count (\(listCount)).")
    }
}

/// Captures caller-owned scroll-view values changed by the smooth engine.
@MainActor
private struct ListScrollState {
    /// The scroll view that owns the captured state, held weakly.
    weak var scrollView: UIScrollView?
    /// The original content inset.
    let contentInset: UIEdgeInsets
    /// The original vertical scroll-indicator insets.
    let verticalScrollIndicatorInsets: UIEdgeInsets
    /// The original automatic content-inset adjustment behavior.
    let contentInsetAdjustmentBehavior: UIScrollView.ContentInsetAdjustmentBehavior
    /// The original status-bar scroll-to-top participation value.
    let scrollsToTop: Bool

    /// Captures the values that smooth preparation may change.
    ///
    /// - Parameter scrollView: The list scroll view whose values are captured.
    init(_ scrollView: UIScrollView) {
        self.scrollView = scrollView
        self.contentInset = scrollView.contentInset
        self.verticalScrollIndicatorInsets = scrollView.verticalScrollIndicatorInsets
        self.contentInsetAdjustmentBehavior = scrollView.contentInsetAdjustmentBehavior
        self.scrollsToTop = scrollView.scrollsToTop
    }

    /// Restores the captured values to a surviving list scroll view.
    ///
    /// - Parameter scrollView: The list scroll view to restore.
    func restore(to scrollView: UIScrollView) {
        scrollView.contentInset = contentInset
        scrollView.verticalScrollIndicatorInsets = verticalScrollIndicatorInsets
        scrollView.contentInsetAdjustmentBehavior = contentInsetAdjustmentBehavior
        scrollView.scrollsToTop = scrollsToTop
    }
}
#endif
