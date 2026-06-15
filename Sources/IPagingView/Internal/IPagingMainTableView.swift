//
//  IPagingMainTableView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 经典版使用的主 `UITableView` 子类。
///
/// 关键点：允许它的拖拽手势与内层列表的拖拽手势**同时识别**。这样一次拖拽会同时驱动
/// 主表与当前列表两个 scrollView，再由 `IPagingView` 在各自的 `didScroll` 里夹紧不该移动的一方，
/// 实现 header 滑出 / pin 悬停的嵌套滚动联动。
final class IPagingMainTableView: UITableView {

    // 不用 override：`UIScrollView` 对 `UIGestureRecognizerDelegate` 的遵循是私有的，无法重写。
    // 必须用 @objc(...) 显式指定 selector：UIKit 查询的是
    // `gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:`，
    // 若让 Swift 按参数标签自动生成会得到错误的 selector，导致该回调永不被调用、手势无法同时识别。
    @objc(gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:)
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }
}
#endif
