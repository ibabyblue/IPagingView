//
//  IPagingSmoothView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Smooth 版分页视图：淘宝 / 转转首页那种连续平滑滚动。
///
/// 与经典版不同，header 不再属于一个外层 tableView，而是"借位"在每个列表自身的滚动里
/// （通过 `contentInset.top` 预留空间），再用一个浮动的 header 容器盖在顶部、随当前列表的
/// `contentOffset` 实时定位。因此从 header 顶部用力上滑时，下面的列表会**连续滚动**、不会在 pin 处停顿。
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

    public var currentIndex: Int { container.currentIndex }

    public func reloadData() {
        restorePreparedLists()
        attachedScrollViews.removeAll()
        observers.removeAll()
        container.reload()
    }

    public func scrollToList(at index: Int, animated: Bool) {
        guard let target = container.targetIndex(for: index) else { return }
        if animated {
            isTapScrolling = true
            pin?.pagingDidScroll(toProgress: CGFloat(target)) // 立即把 pin 设到目标，避免动画期间回拨闪动
        }
        container.scroll(toIndex: target, animated: animated)
    }

    // MARK: - 配置与子视图

    private let configurator = IPagingConfigurator()
    private let container = IPagingListContainerView()
    private let controllerHost: IPagingListControllerHost
    /// 浮动的 header 容器（上半部 header，下半部 pin），盖在列表之上。
    private let headerContainer = UIView()

    private var headerHeight: CGFloat { configurator.headerHeight }
    private var pinHeight: CGFloat { configurator.pinHeight }
    /// 每个列表顶部预留的总空间。
    private var totalTop: CGFloat { headerHeight + pinHeight }

    // MARK: - 协调状态

    private var observers: [ObjectIdentifier: ListScrollObserver] = [:]
    private var attachedScrollViews: Set<ObjectIdentifier> = []
    private var originalScrollStates: [ObjectIdentifier: ListScrollState] = [:]
    /// header 已被隐藏的高度，范围 0...headerHeight；用于在切页时保持 header 连续。
    private var headerScrolled: CGFloat = 0
    /// 由 tab 点击触发的翻页动画进行中：期间不让中间进度回拨 pin。
    private var isTapScrolling = false
    private var didApplyDefaultIndex = false

    // MARK: - Init

    public init(configure: (IPagingConfigurator) -> Void) {
        self.controllerHost = IPagingListControllerHost()
        super.init(frame: .zero)
        configure(configurator)
        setup()
    }

    /// 创建分页视图，并让容器自动管理列表 `UIViewController` 的 child containment。
    public init(parentViewController: UIViewController, configure: (IPagingConfigurator) -> Void) {
        self.controllerHost = IPagingListControllerHost(parentViewController: parentViewController)
        super.init(frame: .zero)
        configure(configurator)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Setup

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

    private var pin: (any IPagingPinView)? { configurator.pinView as? any IPagingPinView }

    deinit {
        MainActor.assumeIsolated {
            restorePreparedLists()
        }
    }

    // MARK: - Layout

    public override func layoutSubviews() {
        super.layoutSubviews()
        container.frame = bounds
        configurator.headerView?.frame = CGRect(x: 0, y: 0, width: bounds.width, height: headerHeight)
        configurator.pinView?.frame = CGRect(x: 0, y: headerHeight, width: bounds.width, height: pinHeight)
        layoutHeaderContainer()
        applyDefaultIndexIfNeeded()
    }

    private func applyDefaultIndexIfNeeded() {
        guard !didApplyDefaultIndex, bounds.width > 0, configurator.listCount() > 0 else { return }
        didApplyDefaultIndex = true
        container.scroll(toIndex: configurator.defaultSelectedIndex, animated: false)
    }

    // MARK: - 列表准备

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

    /// 依据当前 header 隐藏量得到列表应处的 contentOffset.y。
    private func restingOffsetY(for scrollView: UIScrollView) -> CGFloat {
        -(originalTopInset(for: scrollView) + totalTop) + headerScrolled
    }

    /// pin 贴顶时（header 完全隐藏）列表的临界 contentOffset.y。
    private func criticalOffsetY(for scrollView: UIScrollView) -> CGFloat {
        -(originalTopInset(for: scrollView) + totalTop) + headerHeight
    }

    // MARK: - 滚动联动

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

    /// 浮动 header 的竖直位置：随 header 隐藏量上移，pin 到顶后停住。
    private func layoutHeaderContainer() {
        headerContainer.frame = CGRect(x: 0, y: -headerScrolled, width: bounds.width, height: totalTop)
    }

    private func originalTopInset(for scrollView: UIScrollView) -> CGFloat {
        originalScrollStates[ObjectIdentifier(scrollView)]?.contentInset.top ?? 0
    }

    private func updateLoadedListsScrollsToTop() {
        container.forEachLoadedList { [weak self] _, list in
            guard let self else { return }
            let scrollView = list.listScrollView()
            scrollView.scrollsToTop = (scrollView === self.container.currentList()?.listScrollView())
        }
    }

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

    private func assertPinCountMatchesListCountIfNeeded() {
        guard let tabBar = configurator.pinView as? IPagingTabBar else { return }
        let listCount = configurator.listCount()
        assert(listCount == 0 || tabBar.itemCount == listCount,
               "IPagingTabBar titles count (\(tabBar.itemCount)) should match list count (\(listCount)).")
    }
}

@MainActor
private struct ListScrollState {
    weak var scrollView: UIScrollView?
    let contentInset: UIEdgeInsets
    let verticalScrollIndicatorInsets: UIEdgeInsets
    let contentInsetAdjustmentBehavior: UIScrollView.ContentInsetAdjustmentBehavior
    let scrollsToTop: Bool

    init(_ scrollView: UIScrollView) {
        self.scrollView = scrollView
        self.contentInset = scrollView.contentInset
        self.verticalScrollIndicatorInsets = scrollView.verticalScrollIndicatorInsets
        self.contentInsetAdjustmentBehavior = scrollView.contentInsetAdjustmentBehavior
        self.scrollsToTop = scrollView.scrollsToTop
    }

    func restore(to scrollView: UIScrollView) {
        scrollView.contentInset = contentInset
        scrollView.verticalScrollIndicatorInsets = verticalScrollIndicatorInsets
        scrollView.contentInsetAdjustmentBehavior = contentInsetAdjustmentBehavior
        scrollView.scrollsToTop = scrollsToTop
    }
}
#endif
