//
//  IPagingConfigurator.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Defines the header, pinned view, list data source, and initial selection for a paging container.
///
/// ``IPagingView`` and ``IPagingSmoothView`` use the same builder-style configuration.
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

    /// The configured header view, or `nil` when the container has no header.
    private(set) var headerView: UIView?
    /// The nonnegative header height, measured in points.
    private(set) var headerHeight: CGFloat = 0

    /// Registers the header that scrolls away above the pinned view.
    ///
    /// - Parameters:
    ///   - view: The header view to display.
    ///   - height: The header height in points. Negative values clamp to `0`.
    public func header(_ view: UIView, height: CGFloat) {
        headerView = view
        headerHeight = max(0, height)
    }

    // MARK: - Pin（悬停视图）

    /// The configured pinned view, or `nil` when the container has no pin.
    private(set) var pinView: UIView?
    /// The nonnegative pinned-view height, measured in points.
    private(set) var pinHeight: CGFloat = 0

    /// Registers the view that remains pinned after the header scrolls away.
    ///
    /// Pass ``IPagingTabBar`` or any custom `UIView`. A view conforming to
    /// ``IPagingPinView`` receives two-way page synchronization automatically.
    ///
    /// - Parameters:
    ///   - view: The view to pin above the current list.
    ///   - height: The pin height in points. Negative values clamp to `0`.
    public func pin(_ view: UIView, height: CGFloat) {
        pinView = view
        pinHeight = max(0, height)
    }

    // MARK: - Lists（列表数据源）

    /// A closure returning the current number of lists.
    private(set) var listCount: () -> Int = { 0 }
    /// A closure returning the stable list object for an index.
    private(set) var listProvider: ((Int) -> IPagingListViewDelegate)?
    /// Strongly retains the fixed list array registered by ``lists(_:)``.
    private var retainedLists: [IPagingListViewDelegate] = []

    /// Registers a lazily requested list collection.
    ///
    /// Return the same stable list object each time an index is requested. The
    /// paging container retains loaded lists until ``IPagingView/reloadData()`` or
    /// ``IPagingSmoothView/reloadData()`` discards the current collection.
    ///
    /// - Parameters:
    ///   - count: A closure returning the current number of lists.
    ///   - at: A closure returning the list for a valid index.
    public func lists(count: @escaping () -> Int,
                      at: @escaping (Int) -> IPagingListViewDelegate) {
        listCount = count
        listProvider = at
    }

    /// Registers and retains a fixed array of lists.
    ///
    /// - Parameter items: Stable list objects in page order.
    public func lists(_ items: [IPagingListViewDelegate]) {
        retainedLists = items
        listCount = { items.count }
        listProvider = { items[$0] }
    }

    // MARK: - Options

    /// The initially selected page index.
    ///
    /// The default is `0`. The container clamps the value after it knows the list count.
    public var defaultSelectedIndex: Int = 0
}
#endif
