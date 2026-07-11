//
//  IPagingViewTests.swift
//  IPagingViewTests
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
@testable import IPagingView

final class PagingMathTests: XCTestCase {

    // MARK: - clamp

    func test_clamp_withinRange() {
        XCTAssertEqual(PagingMath.clamp(5, 0, 10), 5)
    }

    func test_clamp_belowLower() {
        XCTAssertEqual(PagingMath.clamp(-3, 0, 10), 0)
    }

    func test_clamp_aboveUpper() {
        XCTAssertEqual(PagingMath.clamp(42, 0, 10), 10)
    }

    func test_clamp_invalidRange_returnsLower() {
        XCTAssertEqual(PagingMath.clamp(5, 10, 0), 10)
    }

    // MARK: - progress

    func test_progress_exactPage() {
        XCTAssertEqual(PagingMath.progress(offsetX: 200, pageWidth: 100, count: 3), 2, accuracy: 0.0001)
    }

    func test_progress_halfPage() {
        XCTAssertEqual(PagingMath.progress(offsetX: 150, pageWidth: 100, count: 3), 1.5, accuracy: 0.0001)
    }

    func test_progress_clampedToLastPage() {
        XCTAssertEqual(PagingMath.progress(offsetX: 9999, pageWidth: 100, count: 3), 2, accuracy: 0.0001)
    }

    func test_progress_negativeOffset_clampedToZero() {
        XCTAssertEqual(PagingMath.progress(offsetX: -50, pageWidth: 100, count: 3), 0, accuracy: 0.0001)
    }

    func test_progress_zeroPageWidth_returnsZero() {
        XCTAssertEqual(PagingMath.progress(offsetX: 100, pageWidth: 0, count: 3), 0, accuracy: 0.0001)
    }

    func test_progress_zeroCount_returnsZero() {
        XCTAssertEqual(PagingMath.progress(offsetX: 100, pageWidth: 100, count: 0), 0, accuracy: 0.0001)
    }

    // MARK: - index(forProgress:)

    func test_index_rounding() {
        XCTAssertEqual(PagingMath.index(forProgress: 1.4, count: 5), 1)
        XCTAssertEqual(PagingMath.index(forProgress: 1.6, count: 5), 2)
    }

    func test_index_clampedToRange() {
        XCTAssertEqual(PagingMath.index(forProgress: 99, count: 5), 4)
        XCTAssertEqual(PagingMath.index(forProgress: -2, count: 5), 0)
    }

    func test_index_fromOffset() {
        XCTAssertEqual(PagingMath.index(offsetX: 250, pageWidth: 100, count: 5), 3) // 2.5 -> 3
    }

    // MARK: - loadWindow

    func test_loadWindow_middlePage() {
        XCTAssertEqual(PagingMath.loadWindow(current: 2, count: 5), 1...3)
    }

    func test_loadWindow_firstPage() {
        XCTAssertEqual(PagingMath.loadWindow(current: 0, count: 5), 0...1)
    }

    func test_loadWindow_lastPage() {
        XCTAssertEqual(PagingMath.loadWindow(current: 4, count: 5), 3...4)
    }

    func test_loadWindow_singlePage() {
        XCTAssertEqual(PagingMath.loadWindow(current: 0, count: 1), 0...0)
    }

    func test_loadWindow_emptyReturnsNil() {
        XCTAssertNil(PagingMath.loadWindow(current: 0, count: 0))
    }

    func test_loadWindow_radiusTwo() {
        XCTAssertEqual(PagingMath.loadWindow(current: 3, count: 10, radius: 2), 1...5)
    }
}

#if canImport(UIKit)
import UIKit

final class IPagingTabBarStyleTests: XCTestCase {

    @MainActor
    func test_defaultStyle_values() {
        let style = IPagingTabBarStyle()
        XCTAssertEqual(style.indicatorHeight, 3)
        XCTAssertEqual(style.indicatorWidthRatio, 0.6, accuracy: 0.0001)
        XCTAssertEqual(style.itemSpacing, 24)
        XCTAssertEqual(style.selectedColor, .label)
        XCTAssertEqual(style.unselectedColor, .secondaryLabel)
        XCTAssertEqual(style.minItemWidth, 44)
    }

    @MainActor
    func test_tabBar_usesMinimumItemWidthForShortTitles() {
        let style = IPagingTabBarStyle(minItemWidth: 60)
        let tabBar = IPagingTabBar(titles: ["A"], style: style)
        tabBar.frame = CGRect(x: 0, y: 0, width: 200, height: 44)
        tabBar.layoutIfNeeded()

        let label = tabBar.allSubviews.compactMap { $0 as? UILabel }.first
        XCTAssertEqual(label?.frame.width ?? 0, 60, accuracy: 0.0001)
    }

    @MainActor
    func test_styleClampsInvalidNumericValues() {
        let style = IPagingTabBarStyle(
            indicatorHeight: -3,
            indicatorWidthRatio: 3,
            itemSpacing: -12,
            minItemWidth: -44,
            contentInset: -16
        )

        XCTAssertEqual(style.indicatorHeight, 0)
        XCTAssertEqual(style.indicatorWidthRatio, 1)
        XCTAssertEqual(style.itemSpacing, 0)
        XCTAssertEqual(style.minItemWidth, 0)
        XCTAssertEqual(style.contentInset, 0)
    }
}

final class IPagingConfiguratorTests: XCTestCase {

    @MainActor
    func test_header_setsViewAndHeight() {
        let configurator = IPagingConfigurator()
        let header = UIView()
        configurator.header(header, height: 200)
        XCTAssertTrue(configurator.headerView === header)
        XCTAssertEqual(configurator.headerHeight, 200)
    }

    @MainActor
    func test_negativeHeights_clampedToZero() {
        let configurator = IPagingConfigurator()
        configurator.header(UIView(), height: -10)
        configurator.pin(UIView(), height: -5)
        XCTAssertEqual(configurator.headerHeight, 0)
        XCTAssertEqual(configurator.pinHeight, 0)
    }

    @MainActor
    func test_listsArray_setsCountAndProvider() {
        let configurator = IPagingConfigurator()
        let lists: [IPagingListViewDelegate] = [StubList(), StubList(), StubList()]
        configurator.lists(lists)
        XCTAssertEqual(configurator.listCount(), 3)
        XCTAssertTrue(configurator.listProvider?(1) === lists[1])
    }

    @MainActor
    func test_defaultSelectedIndex_defaultsToZero() {
        XCTAssertEqual(IPagingConfigurator().defaultSelectedIndex, 0)
    }
}

final class IPagingSmoothViewBehaviorTests: XCTestCase {

    @MainActor
    func test_smoothView_preservesExistingListInsetsWhenAddingPagingTopSpace() {
        let list = StubList()
        list.scrollView.contentInset = UIEdgeInsets(top: 12, left: 3, bottom: 8, right: 5)
        list.scrollView.verticalScrollIndicatorInsets = UIEdgeInsets(top: 7, left: 0, bottom: 9, right: 0)
        let paging = IPagingSmoothView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists([list])
        }

        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        XCTAssertEqual(list.scrollView.contentInset.top, 156)
        XCTAssertEqual(list.scrollView.contentInset.left, 3)
        XCTAssertEqual(list.scrollView.contentInset.bottom, 8)
        XCTAssertEqual(list.scrollView.contentInset.right, 5)
        XCTAssertEqual(list.scrollView.verticalScrollIndicatorInsets.top, 151)
        XCTAssertEqual(list.scrollView.verticalScrollIndicatorInsets.bottom, 9)
    }

    @MainActor
    func test_smoothView_reloadRestoresScrollStateForListsNoLongerLoaded() {
        let oldList = StubList()
        oldList.scrollView.contentInset = UIEdgeInsets(top: 12, left: 3, bottom: 8, right: 5)
        oldList.scrollView.verticalScrollIndicatorInsets = UIEdgeInsets(top: 7, left: 0, bottom: 9, right: 0)
        oldList.scrollView.contentInsetAdjustmentBehavior = .automatic
        oldList.scrollView.scrollsToTop = false
        let newList = StubList()
        var lists = [oldList]
        let paging = IPagingSmoothView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists(count: { lists.count }, at: { lists[$0] })
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        lists = [newList]
        paging.reloadData()

        XCTAssertEqual(oldList.scrollView.contentInset.top, 12)
        XCTAssertEqual(oldList.scrollView.contentInset.left, 3)
        XCTAssertEqual(oldList.scrollView.contentInset.bottom, 8)
        XCTAssertEqual(oldList.scrollView.contentInset.right, 5)
        XCTAssertEqual(oldList.scrollView.verticalScrollIndicatorInsets.top, 7)
        XCTAssertEqual(oldList.scrollView.verticalScrollIndicatorInsets.bottom, 9)
        XCTAssertEqual(oldList.scrollView.contentInsetAdjustmentBehavior, .automatic)
        XCTAssertFalse(oldList.scrollView.scrollsToTop)
        XCTAssertEqual(newList.scrollView.contentInset.top, 144)
    }

    @MainActor
    func test_smoothView_scrollsToTopFollowsCurrentListAfterProgrammaticPageChange() {
        let lists = [StubList(), StubList(), StubList()]
        let paging = IPagingSmoothView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists(lists)
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        paging.scrollToList(at: 1, animated: false)

        XCTAssertFalse(lists[0].scrollView.scrollsToTop)
        XCTAssertTrue(lists[1].scrollView.scrollsToTop)
        XCTAssertFalse(lists[2].scrollView.scrollsToTop)

        paging.scrollToList(at: 0, animated: false)

        XCTAssertTrue(lists[0].scrollView.scrollsToTop)
        XCTAssertFalse(lists[1].scrollView.scrollsToTop)
        XCTAssertFalse(lists[2].scrollView.scrollsToTop)
    }

    @MainActor
    func test_scrollToListAnimatedClampsIndexBeforeUpdatingPin() {
        let pin = RecordingPinView()
        let paging = IPagingSmoothView { make in
            make.header(UIView(), height: 100)
            make.pin(pin, height: 44)
            make.lists([StubList(), StubList(), StubList()])
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()
        pin.progresses.removeAll()

        paging.scrollToList(at: 99, animated: true)

        XCTAssertEqual(pin.progresses.first, 2)
    }

    @MainActor
    func test_smoothViewPinSelectionSwitchesToTargetListImmediately() {
        let pin = RecordingPinView()
        let paging = IPagingSmoothView { make in
            make.header(UIView(), height: 100)
            make.pin(pin, height: 44)
            make.lists([StubList(), StubList(), StubList()])
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        pin.select(index: 2)

        XCTAssertEqual(paging.currentIndex, 2)
        XCTAssertFalse(isTapScrolling(in: paging))
    }

    @MainActor
    func test_smoothViewReportsOnlyActuallyVisibleListTransitions() {
        let lists = [StubList(), StubList(), StubList()]
        let paging = IPagingSmoothView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists(lists)
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        XCTAssertEqual(lists[0].events, ["appear:0"])
        XCTAssertEqual(lists[1].events, [])
        XCTAssertEqual(lists[2].events, [])

        lists.forEach { $0.events.removeAll() }
        paging.scrollToList(at: 2, animated: false)

        XCTAssertEqual(lists[0].events, ["disappear:0"])
        XCTAssertEqual(lists[1].events, [])
        XCTAssertEqual(lists[2].events, ["appear:2"])

        lists.forEach { $0.events.removeAll() }
        paging.scrollToList(at: 2, animated: false)

        XCTAssertEqual(lists[0].events, [])
        XCTAssertEqual(lists[1].events, [])
        XCTAssertEqual(lists[2].events, [])
    }
}

final class IPagingViewBehaviorTests: XCTestCase {

    @MainActor
    func test_classicViewReloadRestoresScrollsToTopForListsNoLongerLoaded() {
        let oldList = StubList()
        oldList.scrollView.scrollsToTop = true
        let newList = StubList()
        var lists = [oldList]
        let paging = IPagingView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists(count: { lists.count }, at: { lists[$0] })
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        XCTAssertFalse(oldList.scrollView.scrollsToTop)

        lists = [newList]
        paging.reloadData()

        XCTAssertTrue(oldList.scrollView.scrollsToTop)
    }

    @MainActor
    func test_classicViewPinSelectionSwitchesToTargetListImmediately() {
        let pin = RecordingPinView()
        let paging = IPagingView { make in
            make.header(UIView(), height: 100)
            make.pin(pin, height: 44)
            make.lists([StubList(), StubList(), StubList()])
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        pin.select(index: 2)

        XCTAssertEqual(paging.currentIndex, 2)
        XCTAssertFalse(isTapScrolling(in: paging))
    }

    @MainActor
    func test_classicViewReportsOnlyActuallyVisibleListTransitions() {
        let lists = [StubList(), StubList(), StubList()]
        let paging = IPagingView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists(lists)
        }
        paging.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        paging.layoutIfNeeded()

        XCTAssertEqual(lists[0].events, ["appear:0"])
        XCTAssertEqual(lists[1].events, [])
        XCTAssertEqual(lists[2].events, [])

        lists.forEach { $0.events.removeAll() }
        paging.scrollToList(at: 2, animated: false)

        XCTAssertEqual(lists[0].events, ["disappear:0"])
        XCTAssertEqual(lists[1].events, [])
        XCTAssertEqual(lists[2].events, ["appear:2"])

        lists.forEach { $0.events.removeAll() }
        paging.scrollToList(at: 2, animated: false)

        XCTAssertEqual(lists[0].events, [])
        XCTAssertEqual(lists[1].events, [])
        XCTAssertEqual(lists[2].events, [])
    }
}

final class IPagingViewControllerContainmentTests: XCTestCase {

    @MainActor
    func test_pagingViewAttachesLoadedListViewControllersToParent() {
        let parent = UIViewController()
        let list = StubListViewController()
        let paging = IPagingView(parentViewController: parent) { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists([list])
        }

        let window = installInWindow(paging, parent: parent)
        defer { window.isHidden = true }
        paging.layoutIfNeeded()

        XCTAssertTrue(list.parent === parent)
        XCTAssertTrue(list.didMoveToParent)
        XCTAssertTrue(list.view.superview != nil)
    }

    @MainActor
    func test_smoothViewReloadDetachesPreviouslyLoadedListViewControllers() {
        let parent = UIViewController()
        let oldList = StubListViewController()
        let newList = StubListViewController()
        var lists = [oldList]
        let paging = IPagingSmoothView(parentViewController: parent) { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists(count: { lists.count }, at: { lists[$0] })
        }
        let window = installInWindow(paging, parent: parent)
        defer { window.isHidden = true }
        paging.layoutIfNeeded()

        lists = [newList]
        paging.reloadData()

        XCTAssertNil(oldList.parent)
        XCTAssertTrue(oldList.willMoveToNilParent)
        XCTAssertTrue(oldList.removeFromParentWasCalled)
        XCTAssertTrue(newList.parent === parent)
    }

    @MainActor
    func test_pagingViewStillSupportsPlainUIViewListsWithoutParentViewController() {
        let parent = UIViewController()
        let list = StubList()
        let paging = IPagingView { make in
            make.header(UIView(), height: 100)
            make.pin(UIView(), height: 44)
            make.lists([list])
        }

        let window = installInWindow(paging, parent: parent)
        defer { window.isHidden = true }
        paging.layoutIfNeeded()

        XCTAssertTrue(list.view.superview != nil)
    }

    @MainActor
    func test_viewControllerListWithoutParentViewControllerReportsMisuse() {
        let host = IPagingListControllerHost()
        let list = StubListViewController()
        var messages: [String] = []
        let originalReporter = IPagingListControllerHost.issueReporter
        IPagingListControllerHost.issueReporter = { messages.append($0) }
        defer { IPagingListControllerHost.issueReporter = originalReporter }

        host.attach(list)

        XCTAssertNil(list.parent)
        XCTAssertEqual(messages.count, 1)
        XCTAssertTrue(messages[0].contains("init(parentViewController:configure:)"))
    }
}

final class IPagingMainTableViewTests: XCTestCase {

    /// 回归守护：主表必须以正确的 ObjC selector 导出"同时识别手势"回调，
    /// 否则手势无法与内层列表同时识别（表现为：必须先把 header 滑到 pin 才能滚动列表）。
    @MainActor
    func test_simultaneousGestureSelector_isExported() {
        let table = IPagingMainTableView(frame: .zero, style: .plain)
        let selector = NSSelectorFromString("gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:")
        XCTAssertTrue(table.responds(to: selector))
    }

    @MainActor
    func test_simultaneousRecognition_returnsTrue() {
        let table = IPagingMainTableView(frame: .zero, style: .plain)
        let result = table.gestureRecognizer(UIPanGestureRecognizer(),
                                             shouldRecognizeSimultaneouslyWith: UIPanGestureRecognizer())
        XCTAssertTrue(result)
    }
}

/// 测试用的最小列表实现。
@MainActor
private final class StubList: IPagingListViewDelegate {
    let scrollView = UIScrollView()
    let view = UIView()
    var events: [String] = []
    func listView() -> UIView { view }
    func listScrollView() -> UIScrollView { scrollView }
    func listViewDidAppear(at index: Int) { events.append("appear:\(index)") }
    func listViewDidDisappear(at index: Int) { events.append("disappear:\(index)") }
}

@MainActor
private final class StubListViewController: UIViewController, IPagingListViewDelegate {
    let scrollView = UIScrollView()
    private(set) var didMoveToParent = false
    private(set) var willMoveToNilParent = false
    private(set) var removeFromParentWasCalled = false

    override func loadView() {
        view = scrollView
    }

    func listView() -> UIView { view }
    func listScrollView() -> UIScrollView {
        _ = view
        return scrollView
    }

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        if parent != nil { didMoveToParent = true }
    }

    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent)
        if parent == nil { willMoveToNilParent = true }
    }

    override func removeFromParent() {
        removeFromParentWasCalled = true
        super.removeFromParent()
    }
}

@MainActor
private final class RecordingPinView: UIView, IPagingPinView {
    var onPagingSelect: ((Int) -> Void)?
    var progresses: [CGFloat] = []

    func pagingDidScroll(toProgress progress: CGFloat) {
        progresses.append(progress)
    }

    func select(index: Int) {
        onPagingSelect?(index)
    }
}

private extension UIView {
    var allSubviews: [UIView] {
        subviews + subviews.flatMap(\.allSubviews)
    }
}

private func isTapScrolling(in value: Any) -> Bool {
    Mirror(reflecting: value).children.first { $0.label == "isTapScrolling" }?.value as? Bool ?? false
}

@MainActor
private func installInWindow(_ view: UIView, parent: UIViewController) -> UIWindow {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
    window.rootViewController = parent
    parent.view.frame = window.bounds
    view.frame = parent.view.bounds
    parent.view.addSubview(view)
    window.makeKeyAndVisible()
    return window
}
#endif
