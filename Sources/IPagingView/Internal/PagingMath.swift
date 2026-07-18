//
//  PagingMath.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import CoreGraphics

/// Platform-independent numeric helpers used by paging layout and selection.
enum PagingMath {

    /// Clamps a value to a closed interval.
    ///
    /// - Parameters:
    ///   - value: The value to clamp.
    ///   - lower: The lower interval bound.
    ///   - upper: The upper interval bound.
    /// - Returns: The clamped value, or `lower` when `lower` exceeds `upper`.
    static func clamp<T: Comparable>(_ value: T, _ lower: T, _ upper: T) -> T {
        guard lower <= upper else { return lower }
        return min(max(value, lower), upper)
    }

    /// Converts a horizontal content offset to continuous page progress.
    ///
    /// - Parameters:
    ///   - offsetX: The horizontal content offset in points.
    ///   - pageWidth: The width of one page in points.
    ///   - count: The total page count.
    /// - Returns: Progress clamped to `0...(count - 1)`, or `0` for invalid input.
    static func progress(offsetX: CGFloat, pageWidth: CGFloat, count: Int) -> CGFloat {
        guard pageWidth > 0, count > 0 else { return 0 }
        let raw = offsetX / pageWidth
        return clamp(raw, 0, CGFloat(count - 1))
    }

    /// Converts continuous progress to the nearest valid page index.
    ///
    /// - Parameters:
    ///   - progress: Continuous progress measured in pages.
    ///   - count: The total page count.
    /// - Returns: The rounded, clamped page index, or `0` when the count is empty.
    static func index(forProgress progress: CGFloat, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let rounded = Int((progress).rounded())
        return clamp(rounded, 0, count - 1)
    }

    /// Converts a horizontal content offset directly to a page index.
    ///
    /// - Parameters:
    ///   - offsetX: The horizontal content offset in points.
    ///   - pageWidth: The width of one page in points.
    ///   - count: The total page count.
    /// - Returns: The nearest valid page index.
    static func index(offsetX: CGFloat, pageWidth: CGFloat, count: Int) -> Int {
        let p = progress(offsetX: offsetX, pageWidth: pageWidth, count: count)
        return index(forProgress: p, count: count)
    }

    /// Returns the closed range of page indexes to keep loaded around a current page.
    ///
    /// - Parameters:
    ///   - current: The current page index, clamped into the data source.
    ///   - count: The total page count.
    ///   - radius: The number of neighboring pages to retain on each side.
    /// - Returns: A valid closed range, or `nil` when the page count is empty.
    static func loadWindow(current: Int, count: Int, radius: Int = 1) -> ClosedRange<Int>? {
        guard count > 0 else { return nil }
        let c = clamp(current, 0, count - 1)
        let lo = clamp(c - radius, 0, count - 1)
        let hi = clamp(c + radius, 0, count - 1)
        return lo...hi
    }
}
