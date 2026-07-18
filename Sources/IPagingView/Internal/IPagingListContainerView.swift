//
//  IPagingListContainerView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Hosts lazily loaded lists in a horizontally paging scroll view.
///
/// Lists are retained after first loading until ``reload()``. This preserves each
/// list's scroll position, refresh controls, and controller identity across paging.
@MainActor
final class IPagingListContainerView: UIView, UIScrollViewDelegate {

    // MARK: - 数据源

    /// A closure returning the current number of pages.
    var listCount: () -> Int = { 0 }
    /// A closure returning the stable list object for a valid page index.
    var listProvider: (Int) -> IPagingListViewDelegate = {
        fatalError("listProvider 未设置，索引 \($0)")
    }
    /// The optional host that manages controller-backed list containment.
    var controllerHost: IPagingListControllerHost?

    // MARK: - 回调

    /// A callback that receives continuous horizontal progress measured in pages.
    var onProgress: ((CGFloat) -> Void)?
    /// A callback invoked after a list is created and installed for the first time.
    var onListLoaded: ((Int, IPagingListViewDelegate) -> Void)?
    /// A callback invoked after paging settles on an index.
    var onIndexChanged: ((Int) -> Void)?
    /// A callback invoked when the user begins horizontal dragging.
    var willBeginDragging: (() -> Void)?

    // MARK: - 状态

    /// The page index nearest to the current horizontal offset.
    private(set) var currentIndex: Int = 0
    /// Lists retained by page index for the current data-source generation.
    private var loadedLists: [Int: IPagingListViewDelegate] = [:]
    /// The index that most recently received an appearance callback.
    private var lastAppearedIndex: Int?

    /// The horizontally paging scroll view that owns installed list views.
    let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.isPagingEnabled = true
        sv.showsHorizontalScrollIndicator = false
        sv.showsVerticalScrollIndicator = false
        sv.bounces = false
        sv.scrollsToTop = false
        sv.contentInsetAdjustmentBehavior = .never
        return sv
    }()

    // MARK: - Init

    /// Creates the container and installs its horizontal scroll view.
    ///
    /// - Parameter frame: The container's initial frame.
    override init(frame: CGRect) {
        super.init(frame: frame)
        scrollView.delegate = self
        addSubview(scrollView)
    }

    /// Unavailable because the container supports programmatic construction only.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - 查询

    /// Returns a list only when that page has already loaded.
    ///
    /// - Parameter index: The page index to query.
    /// - Returns: The retained list, or `nil` when the page is not loaded.
    func list(at index: Int) -> IPagingListViewDelegate? { loadedLists[index] }

    /// Returns the loaded list for ``currentIndex``.
    ///
    /// - Returns: The current list, or `nil` before it is installed.
    func currentList() -> IPagingListViewDelegate? { loadedLists[currentIndex] }

    /// Converts an external page index to the current data-source range.
    ///
    /// - Parameter index: The requested page index.
    /// - Returns: A clamped index, or `nil` when the data source is empty.
    func targetIndex(for index: Int) -> Int? {
        let count = listCount()
        guard count > 0 else { return nil }
        return PagingMath.clamp(index, 0, count - 1)
    }

    /// Visits every list loaded in the current data-source generation.
    ///
    /// - Parameter body: A closure receiving each page index and list object.
    func forEachLoadedList(_ body: (Int, IPagingListViewDelegate) -> Void) {
        for (index, list) in loadedLists { body(index, list) }
    }

    // MARK: - 控制

    /// Discards loaded lists, detaches hosted controllers, and loads the current window again.
    ///
    /// The current index is clamped to the new list count. The currently visible
    /// list receives a disappearance callback before the old generation is removed.
    func reload() {
        disappearCurrentListIfNeeded()
        controllerHost?.detachAll()
        for (_, list) in loadedLists {
            list.listView().removeFromSuperview()
        }
        loadedLists.removeAll()
        currentIndex = PagingMath.clamp(currentIndex, 0, max(0, listCount() - 1))
        setNeedsLayout()
        layoutIfNeeded()
        loadVisibleLists()
        commitVisibleIndex(currentIndex)
    }

    /// Scrolls to a clamped page index.
    ///
    /// A nonanimated transition commits visibility and emits progress and index
    /// callbacks synchronously. An animated transition commits when scrolling settles.
    ///
    /// - Parameters:
    ///   - index: The requested page index.
    ///   - animated: Whether UIKit should animate the horizontal offset change.
    func scroll(toIndex index: Int, animated: Bool) {
        guard let target = targetIndex(for: index), bounds.width > 0 else { return }
        scrollView.setContentOffset(CGPoint(x: CGFloat(target) * bounds.width, y: 0), animated: animated)
        if !animated {
            currentIndex = target
            loadVisibleLists()
            commitVisibleIndex(target)
            onProgress?(CGFloat(target))
            onIndexChanged?(target)
        }
    }

    // MARK: - Layout

    /// Sizes horizontal pages, preserves current-page alignment, and loads neighbors.
    override func layoutSubviews() {
        super.layoutSubviews()
        let count = listCount()
        let pageWidth = bounds.width
        let pageHeight = bounds.height
        guard pageWidth > 0 else { return }

        scrollView.frame = bounds
        scrollView.contentSize = CGSize(width: pageWidth * CGFloat(count), height: pageHeight)
        // 保持当前页对齐（旋转/尺寸变化时）。
        scrollView.contentOffset = CGPoint(x: CGFloat(currentIndex) * pageWidth, y: 0)

        for (index, list) in loadedLists {
            list.listView().frame = CGRect(x: CGFloat(index) * pageWidth, y: 0, width: pageWidth, height: pageHeight)
        }
        loadVisibleLists()
    }

    // MARK: - 懒加载

    /// Loads the current page and one neighboring page on each side when needed.
    private func loadVisibleLists() {
        let count = listCount()
        guard count > 0, bounds.width > 0,
              let window = PagingMath.loadWindow(current: currentIndex, count: count, radius: 1) else { return }

        let pageWidth = bounds.width
        let pageHeight = bounds.height
        for index in window where loadedLists[index] == nil {
            let list = listProvider(index)
            controllerHost?.attach(list)
            let view = list.listView()
            view.frame = CGRect(x: CGFloat(index) * pageWidth, y: 0, width: pageWidth, height: pageHeight)
            scrollView.addSubview(view)
            controllerHost?.didInstallView(for: list)
            loadedLists[index] = list
            onListLoaded?(index, list)
        }
    }

    // MARK: - UIScrollViewDelegate

    /// Notifies the owning engine that horizontal user interaction began.
    ///
    /// - Parameter scrollView: The container's horizontal scroll view.
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        willBeginDragging?()
    }

    /// Emits continuous progress and updates the lazy-loading window during paging.
    ///
    /// - Parameter scrollView: The container's horizontal scroll view.
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let count = listCount()
        let progress = PagingMath.progress(offsetX: scrollView.contentOffset.x, pageWidth: bounds.width, count: count)
        onProgress?(progress)
        // 滚动中按当前可见页更新加载窗口。
        let visibleIndex = PagingMath.index(forProgress: progress, count: count)
        if visibleIndex != currentIndex {
            currentIndex = visibleIndex
            loadVisibleLists()
        }
    }

    /// Commits the visible index after deceleration ends.
    ///
    /// - Parameter scrollView: The container's horizontal scroll view.
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { settle() }
    /// Commits the visible index after a programmatic scroll animation ends.
    ///
    /// - Parameter scrollView: The container's horizontal scroll view.
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) { settle() }
    /// Commits immediately when dragging ends without deceleration.
    ///
    /// - Parameters:
    ///   - scrollView: The container's horizontal scroll view.
    ///   - decelerate: Whether UIKit will continue decelerating.
    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { settle() }
    }

    /// Resolves the nearest page, loads its window, commits visibility, and emits selection.
    private func settle() {
        let count = listCount()
        let index = PagingMath.index(offsetX: scrollView.contentOffset.x, pageWidth: bounds.width, count: count)
        currentIndex = index
        loadVisibleLists()
        commitVisibleIndex(index)
        onIndexChanged?(index)
    }

    /// Sends balanced disappearance and appearance callbacks for a settled page.
    ///
    /// - Parameter index: The valid page index that became visible.
    private func commitVisibleIndex(_ index: Int) {
        guard targetIndex(for: index) != nil else { return }
        guard lastAppearedIndex != index else { return }

        if let oldIndex = lastAppearedIndex,
           let oldList = loadedLists[oldIndex] {
            oldList.listViewDidDisappear(at: oldIndex)
        }

        lastAppearedIndex = index
        loadedLists[index]?.listViewDidAppear(at: index)
    }

    /// Sends a final disappearance callback before the current generation is removed.
    private func disappearCurrentListIfNeeded() {
        guard let index = lastAppearedIndex else { return }
        loadedLists[index]?.listViewDidDisappear(at: index)
        lastAppearedIndex = nil
    }
}
#endif
