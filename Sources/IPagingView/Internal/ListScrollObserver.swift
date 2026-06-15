//
//  ListScrollObserver.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 通过 KVO 观察某个 `UIScrollView` 的 `contentOffset`，把变化回调给分页协调引擎。
///
/// 这是"去糟粕"的关键：列表无需在自己的 `scrollViewDidScroll` 里手动回调，
/// 由分页容器统一观察。`token` 在 `deinit` 时随对象释放，自动停止观察。
@MainActor
final class ListScrollObserver {

    /// 被观察的 scrollView（弱引用，避免与列表互相强持有）。
    private(set) weak var scrollView: UIScrollView?

    /// contentOffset 变化回调：参数为 (旧值, 新值)。
    private let onChange: (CGPoint, CGPoint) -> Void

    private var token: NSKeyValueObservation?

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

    /// 主动停止观察（一般无需手动调用，对象释放即停止）。
    func invalidate() {
        token?.invalidate()
        token = nil
    }

    deinit {
        token?.invalidate()
    }
}
#endif
