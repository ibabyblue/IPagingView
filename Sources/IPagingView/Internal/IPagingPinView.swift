//
//  IPagingPinView.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Synchronizes a pinned control with horizontal paging progress and selection.
///
/// Any custom `UIView` can conform to receive finger-tracking progress and send
/// user selection back to the paging engine. A nonconforming view remains a
/// valid static pin. ``IPagingTabBar`` provides the built-in implementation.
@MainActor
public protocol IPagingPinView: UIView {

    /// Updates the control for continuous horizontal page progress.
    ///
    /// - Parameter progress: Progress measured in pages; `1.5` lies halfway
    ///   between page indexes `1` and `2`.
    func pagingDidScroll(toProgress progress: CGFloat)

    /// A callback installed by the paging container to receive user selection.
    ///
    /// Invoke the closure with the selected page index. The container clamps the
    /// value to its current list range.
    var onPagingSelect: ((Int) -> Void)? { get set }
}
#endif
