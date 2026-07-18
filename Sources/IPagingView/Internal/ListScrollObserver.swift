//
//  ListScrollObserver.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Observes a list scroll view's content offset and forwards changes to a paging engine.
///
/// The observer owns the KVO token but holds the scroll view weakly. Releasing
/// the observer or calling ``invalidate()`` stops observation.
@MainActor
final class ListScrollObserver {

    /// The observed scroll view, held weakly to avoid retaining the list.
    private(set) weak var scrollView: UIScrollView?

    /// The callback receiving the old and new content offsets.
    private let onChange: (CGPoint, CGPoint) -> Void

    /// The KVO token that owns the active observation.
    private var token: NSKeyValueObservation?

    /// Creates and starts a content-offset observation.
    ///
    /// - Parameters:
    ///   - scrollView: The list scroll view to observe weakly.
    ///   - onChange: A main-actor callback receiving distinct old and new offsets.
    init(scrollView: UIScrollView, onChange: @escaping (CGPoint, CGPoint) -> Void) {
        self.scrollView = scrollView
        self.onChange = onChange
        // options 含 .old 与 .new，便于引擎判断滚动方向；initial 不触发避免初始化期间副作用。
        self.token = scrollView.observe(\.contentOffset, options: [.old, .new]) { [weak self] _, change in
            guard let self else { return }
            let old = change.oldValue ?? .zero
            let new = change.newValue ?? .zero
            guard old != new else { return }
            // KVO 回调已在主线程（contentOffset 仅在主线程变更），跳到引擎闭包。
            MainActor.assumeIsolated {
                self.onChange(old, new)
            }
        }
    }

    /// Stops observation before the observer is released.
    func invalidate() {
        token?.invalidate()
        token = nil
    }

    /// Invalidates the KVO token when the observer is released.
    deinit {
        token?.invalidate()
    }
}
#endif
