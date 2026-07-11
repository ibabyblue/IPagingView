//
//  IPagingListContainerView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 横向分页的列表容器：用一个 `isPagingEnabled` 的 `UIScrollView` 承载多个列表。
///
/// 采用 JXPagingView 中"无副作用"的 scrollView 方案：列表**按需懒创建**，
/// 一旦创建便保活直到 `reload()`，从而保留各列表的滚动位置与状态，
/// 也规避了 collectionView 复用导致的下拉刷新回调丢失问题。
@MainActor
final class IPagingListContainerView: UIView, UIScrollViewDelegate {

    // MARK: - 数据源

    var listCount: () -> Int = { 0 }
    var listProvider: (Int) -> IPagingListViewDelegate = {
        fatalError("listProvider 未设置，索引 \($0)")
    }
    var controllerHost: IPagingListControllerHost?

    // MARK: - 回调

    /// 横向滚动时回调连续进度（以"页"为单位）。
    var onProgress: ((CGFloat) -> Void)?
    /// 某个列表首次被创建并加入容器时回调，便于引擎挂载滚动观察、设置 inset 等。
    var onListLoaded: ((Int, IPagingListViewDelegate) -> Void)?
    /// 翻页稳定后当前页索引发生变化时回调。
    var onIndexChanged: ((Int) -> Void)?
    /// 用户开始拖拽横向滚动时回调。
    var willBeginDragging: (() -> Void)?

    // MARK: - 状态

    private(set) var currentIndex: Int = 0
    private var loadedLists: [Int: IPagingListViewDelegate] = [:]
    private var lastAppearedIndex: Int?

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

    override init(frame: CGRect) {
        super.init(frame: frame)
        scrollView.delegate = self
        addSubview(scrollView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - 查询

    /// 返回已加载的列表（未加载则为 nil）。
    func list(at index: Int) -> IPagingListViewDelegate? { loadedLists[index] }

    /// 当前页对应的列表（若已加载）。
    func currentList() -> IPagingListViewDelegate? { loadedLists[currentIndex] }

    /// 将外部页码转换为当前数据源范围内的合法页码。
    func targetIndex(for index: Int) -> Int? {
        let count = listCount()
        guard count > 0 else { return nil }
        return PagingMath.clamp(index, 0, count - 1)
    }

    /// 遍历所有已加载列表。
    func forEachLoadedList(_ body: (Int, IPagingListViewDelegate) -> Void) {
        for (index, list) in loadedLists { body(index, list) }
    }

    // MARK: - 控制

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

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        willBeginDragging?()
    }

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

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { settle() }
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) { settle() }
    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { settle() }
    }

    private func settle() {
        let count = listCount()
        let index = PagingMath.index(offsetX: scrollView.contentOffset.x, pageWidth: bounds.width, count: count)
        currentIndex = index
        loadVisibleLists()
        commitVisibleIndex(index)
        onIndexChanged?(index)
    }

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

    private func disappearCurrentListIfNeeded() {
        guard let index = lastAppearedIndex else { return }
        loadedLists[index]?.listViewDidDisappear(at: index)
        lastAppearedIndex = nil
    }
}
#endif
