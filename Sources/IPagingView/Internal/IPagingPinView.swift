//
//  IPagingPinView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 悬停 pin 视图与分页内容的联动协议。
///
/// pin 视图（通常是 tab 条）可选地实现此协议以获得"跟手"能力：
/// - `pagingDidScroll(toProgress:)`：分页横向滚动时实时回调连续进度，用于驱动指示器/高亮跟随手指；
/// - `onPagingSelect`：用户在 pin 上选中某页时，分页容器注入此闭包以驱动内容切换。
///
/// 任意自定义 `UIView` 实现该协议即可与分页联动；不实现也能作为静态 pin 正常悬停。
/// 内置的 `IPagingTabBar` 已实现该协议。
@MainActor
public protocol IPagingPinView: UIView {

    /// 分页横向滚动时回调，`progress` 为以"页"为单位的连续进度（如 1.5 表示在第 2、3 页之间）。
    func pagingDidScroll(toProgress progress: CGFloat)

    /// 由分页容器注入：当用户在 pin 上选中第 `index` 页时调用，用于驱动内容滚动到对应页。
    var onPagingSelect: ((Int) -> Void)? { get set }
}
#endif
