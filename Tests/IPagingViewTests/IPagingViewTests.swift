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
    private let scrollView = UIScrollView()
    private let view = UIView()
    func listView() -> UIView { view }
    func listScrollView() -> UIScrollView { scrollView }
}
#endif
