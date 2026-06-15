//
//  PagingMath.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics

/// 纯函数集合：分页相关的数值计算，与 UIKit 解耦，便于单元测试。
enum PagingMath {

    /// 把 `value` 夹紧到闭区间 `[lower, upper]`。当区间非法（lower > upper）时返回 `lower`。
    static func clamp<T: Comparable>(_ value: T, _ lower: T, _ upper: T) -> T {
        guard lower <= upper else { return lower }
        return min(max(value, lower), upper)
    }

    /// 横向 contentOffset.x → 连续进度（以"页"为单位）。
    /// - Parameters:
    ///   - offsetX: 横向滚动偏移。
    ///   - pageWidth: 单页宽度。
    ///   - count: 总页数。
    /// - Returns: 夹紧到 `0...(count-1)` 的连续进度；非法输入返回 0。
    static func progress(offsetX: CGFloat, pageWidth: CGFloat, count: Int) -> CGFloat {
        guard pageWidth > 0, count > 0 else { return 0 }
        let raw = offsetX / pageWidth
        return clamp(raw, 0, CGFloat(count - 1))
    }

    /// 连续进度 → 最接近的整数页索引（四舍五入），并夹紧到合法范围。
    static func index(forProgress progress: CGFloat, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let rounded = Int((progress).rounded())
        return clamp(rounded, 0, count - 1)
    }

    /// 横向 contentOffset.x → 当前整数页索引。
    static func index(offsetX: CGFloat, pageWidth: CGFloat, count: Int) -> Int {
        let p = progress(offsetX: offsetX, pageWidth: pageWidth, count: count)
        return index(forProgress: p, count: count)
    }

    /// 懒加载窗口：以 `current` 为中心、左右各保留 `radius` 页，得到需要驻留内存的页索引闭区间 `[lo, hi]`。
    /// 当 `count <= 0` 时返回 `nil`（无可加载页）。
    static func loadWindow(current: Int, count: Int, radius: Int = 1) -> ClosedRange<Int>? {
        guard count > 0 else { return nil }
        let c = clamp(current, 0, count - 1)
        let lo = clamp(c - radius, 0, count - 1)
        let hi = clamp(c + radius, 0, count - 1)
        return lo...hi
    }
}
