//
//  IPagingListViewDelegate.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 分页列表需要实现的协议。
///
/// 一个"列表"可以是任意承载竖向滚动内容的对象（`UIViewController`、自定义 `UIView` 等），
/// 只需告诉 `IPagingView` / `IPagingSmoothView`：
/// 1. 用哪个 `UIView` 作为列表视图（`listView()`）；
/// 2. 该视图内部真正负责竖向滚动的 `UIScrollView` 是哪个（`listScrollView()`）。
/// 3. 若列表由 `UIViewController` 承载，可返回控制器（`listViewController()`）让分页容器管理 child containment。
///
/// 与 JXPagingView 不同，这里**不需要**实现"滚动回调转发"方法——
/// 分页容器内部通过 KVO 观察 `listScrollView()` 的 `contentOffset` 完成联动，列表无需写任何样板代码。
@MainActor
public protocol IPagingListViewDelegate: AnyObject {

    /// 返回作为列表展示的视图。若列表由 `UIViewController` 承载，返回其 `view` 即可。
    func listView() -> UIView

    /// 返回列表内部负责竖向滚动的 `UIScrollView`（`UITableView` / `UICollectionView` 也可）。
    func listScrollView() -> UIScrollView

    /// 若列表由 `UIViewController` 承载，返回对应控制器以便分页容器自动管理 parent/child 关系。
    func listViewController() -> UIViewController?

    /// 当前列表成为分页容器的真实可见页时调用。
    func listViewDidAppear(at index: Int)

    /// 当前列表离开分页容器的真实可见页时调用。
    func listViewDidDisappear(at index: Int)
}

public extension IPagingListViewDelegate {

    /// 默认自动识别直接遵循本协议的 `UIViewController`；纯 `UIView` 列表返回 nil。
    func listViewController() -> UIViewController? {
        self as? UIViewController
    }

    func listViewDidAppear(at index: Int) {}

    func listViewDidDisappear(at index: Int) {}
}
#endif
