//
//  IPagingView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 经典版分页视图：header 可随内容上滑而滑出，pin（tab 条）悬停在顶部，下方是横向分页的多列表。
///
/// 从 header 顶部用力上滑时，内容会在 pin 处停住（这是经典方案的固有行为；若需要"淘宝式"连续滚动，
/// 请使用 `IPagingSmoothView`）。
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

    /// 当前页索引。
    public var currentIndex: Int { container.currentIndex }

    /// 重新加载列表数据（保留 header / pin 配置）。
    public func reloadData() {
        restoreObservedScrollsToTop()
        attachedScrollViews.removeAll()
        observers.removeAll()
        container.reload()
        tableView.reloadData()
    }

    /// 滚动到指定页。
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
    private lazy var tableView = IPagingMainTableView(frame: .zero, style: .plain)

    /// 临界点：主表滚到该 contentOffset.y 时 pin 恰好贴顶、header 完全滑出。
    private var criticalPoint: CGFloat { configurator.headerHeight }

    // MARK: - 协调状态

    /// 每个已加载列表 scrollView 的滚动观察者，key 为 scrollView 的对象标识。
    private var observers: [ObjectIdentifier: ListScrollObserver] = [:]
    private var attachedScrollViews: Set<ObjectIdentifier> = []
    private var originalScrollsToTop: [ObjectIdentifier: Bool] = [:]
    /// 横向翻页进行中时暂停竖向联动。
    private var isHorizontalScrolling = false
    /// 由 tab 点击触发的翻页动画进行中：期间不让中间进度回拨 pin，避免指示器来回闪动。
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

    deinit {
        MainActor.assumeIsolated {
            restoreObservedScrollsToTop()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Setup

    private func setup() {
        setupContainer()
        setupTableView()
        setupPin()
    }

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

    private var pin: (any IPagingPinView)? { configurator.pinView as? any IPagingPinView }

    private func setupPin() {
        if let pinView = pin {
            pinView.onPagingSelect = { [weak self] index in
                self?.scrollToList(at: index, animated: false)
            }
        }
        assertPinCountMatchesListCountIfNeeded()
    }

    private func assertPinCountMatchesListCountIfNeeded() {
        guard let tabBar = configurator.pinView as? IPagingTabBar else { return }
        let listCount = configurator.listCount()
        assert(listCount == 0 || tabBar.itemCount == listCount,
               "IPagingTabBar titles count (\(tabBar.itemCount)) should match list count (\(listCount)).")
    }

    // MARK: - Layout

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

    private func applyDefaultIndexIfNeeded() {
        guard !didApplyDefaultIndex, bounds.width > 0, configurator.listCount() > 0 else { return }
        didApplyDefaultIndex = true
        container.scroll(toIndex: configurator.defaultSelectedIndex, animated: false)
    }

    // MARK: - 列表滚动观察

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

    private func listTop(_ scrollView: UIScrollView) -> CGFloat {
        -scrollView.adjustedContentInset.top
    }

    // MARK: - 嵌套滚动协调
    //
    // 不变式：要么 (主表未到临界 ∧ 当前列表锁顶)，要么 (主表锁在临界 ∧ 当前列表自由滚动)。
    // 两个 didScroll 各自夹紧不该移动的一方，二者收敛到上述稳定态，从而不产生跳变。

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

extension IPagingView: UITableViewDataSource, UITableViewDelegate {

    public func numberOfSections(in tableView: UITableView) -> Int { 1 }

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 1 }

    public func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        max(0, tableView.bounds.height - configurator.pinHeight)
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PagingContentCell.reuseID, for: indexPath) as! PagingContentCell
        cell.install(container)
        return cell
    }

    public func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        configurator.pinView
    }

    public func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        configurator.pinHeight
    }

    public func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        .leastNonzeroMagnitude
    }

    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        // 仅响应主表自身的滚动。
        guard scrollView === tableView else { return }
        mainTableViewDidScroll()
    }
}

// MARK: - 内容承载 Cell

/// 承载横向列表容器的单元格，容器与 contentView 同尺寸。
private final class PagingContentCell: UITableViewCell {
    static let reuseID = "IPagingView.PagingContentCell"

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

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
