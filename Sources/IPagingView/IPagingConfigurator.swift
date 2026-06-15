//
//  IPagingConfigurator.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 分页视图的配置入口（Builder）。
///
/// `IPagingView` 与 `IPagingSmoothView` 共用同一套配置：在初始化闭包里设置
/// header、pin（悬停视图）以及列表数据源。例如：
///
/// ```swift
/// let paging = IPagingView { make in
///     make.header(profileView, height: 200)
///     make.pin(tabBar, height: 44)
///     make.lists(listControllers)        // listControllers: [IPagingListViewDelegate]
/// }
/// ```
@MainActor
public final class IPagingConfigurator {

    // MARK: - Header

    private(set) var headerView: UIView?
    private(set) var headerHeight: CGFloat = 0

    /// 设置可随内容上滑而滑出的顶部 header。
    /// - Parameters:
    ///   - view: header 视图。
    ///   - height: header 高度（pt）。
    public func header(_ view: UIView, height: CGFloat) {
        headerView = view
        headerHeight = max(0, height)
    }

    // MARK: - Pin（悬停视图）

    private(set) var pinView: UIView?
    private(set) var pinHeight: CGFloat = 0

    /// 设置悬停在顶部的 pin 视图（通常是 tab 条）。可传入内置的 `IPagingTabBar` 或任意自定义 `UIView`。
    /// 若该视图实现了 `IPagingPinView`，会自动获得与分页内容的双向联动。
    /// - Parameters:
    ///   - view: pin 视图。
    ///   - height: pin 高度（pt）。
    public func pin(_ view: UIView, height: CGFloat) {
        pinView = view
        pinHeight = max(0, height)
    }

    // MARK: - Lists（列表数据源）

    private(set) var listCount: () -> Int = { 0 }
    private(set) var listProvider: ((Int) -> IPagingListViewDelegate)?
    /// 持有 `lists(_:)` 便捷写法传入的固定数组，避免被提前释放。
    private var retainedLists: [IPagingListViewDelegate] = []

    /// 以"数量 + 工厂"的方式提供列表，列表按需懒创建。
    /// - Parameters:
    ///   - count: 返回列表总数的闭包。
    ///   - at: 根据索引创建（或返回）对应列表的闭包。
    public func lists(count: @escaping () -> Int,
                      at: @escaping (Int) -> IPagingListViewDelegate) {
        listCount = count
        listProvider = at
    }

    /// 以固定数组的便捷方式提供列表。数组由配置器强持有。
    public func lists(_ items: [IPagingListViewDelegate]) {
        retainedLists = items
        listCount = { items.count }
        listProvider = { items[$0] }
    }

    // MARK: - Options

    /// 初次展示时默认选中的页索引，默认 0。
    public var defaultSelectedIndex: Int = 0
}
#endif
