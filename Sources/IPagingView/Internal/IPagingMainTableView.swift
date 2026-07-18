//
//  IPagingMainTableView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// The outer table view used by the classic paging engine.
///
/// It allows its pan gesture and the current list's pan gesture to recognize
/// simultaneously. ``IPagingView`` then clamps whichever scroll view should not
/// move, producing nested header and list coordination.
final class IPagingMainTableView: UITableView {

    // 不用 override：`UIScrollView` 对 `UIGestureRecognizerDelegate` 的遵循是私有的，无法重写。
    // 必须用 @objc(...) 显式指定 selector：UIKit 查询的是
    // `gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:`，
    // 若让 Swift 按参数标签自动生成会得到错误的 selector，导致该回调永不被调用、手势无法同时识别。
    /// Allows simultaneous recognition with an inner list's pan gesture.
    ///
    /// - Parameters:
    ///   - gestureRecognizer: The outer table view's gesture recognizer.
    ///   - otherGestureRecognizer: A competing recognizer, typically from a list.
    /// - Returns: Always `true` so the paging engine can coordinate both offsets.
    @objc(gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:)
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }
}
#endif
