//
//  IPagingTabBarStyle.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Visual metrics and colors used by ``IPagingTabBar``.
public struct IPagingTabBarStyle {

    /// The font used by the selected item.
    public var selectedFont: UIFont
    /// The font used by unselected items.
    public var unselectedFont: UIFont
    /// The text color of the selected item.
    public var selectedColor: UIColor
    /// The text color of unselected items.
    public var unselectedColor: UIColor
    /// The bottom indicator color.
    public var indicatorColor: UIColor
    /// The nonnegative indicator height in points.
    public var indicatorHeight: CGFloat
    /// The indicator width as a clamped `0...1` fraction of the current item width.
    public var indicatorWidthRatio: CGFloat
    /// The nonnegative spacing between adjacent items, in points.
    public var itemSpacing: CGFloat
    /// The nonnegative minimum tappable item width, in points.
    public var minItemWidth: CGFloat
    /// The nonnegative leading and trailing content inset, in points.
    public var contentInset: CGFloat
    /// The tab bar background color.
    public var backgroundColor: UIColor

    /// Creates a tab-bar style.
    ///
    /// - Parameters:
    ///   - selectedFont: The font used by the selected item.
    ///   - unselectedFont: The font used by unselected items.
    ///   - selectedColor: The selected text color.
    ///   - unselectedColor: The unselected text color.
    ///   - indicatorColor: The bottom indicator color.
    ///   - indicatorHeight: The indicator height in points. Negative values clamp to `0`.
    ///   - indicatorWidthRatio: The indicator-to-item width ratio, clamped to `0...1`.
    ///   - itemSpacing: The item spacing in points. Negative values clamp to `0`.
    ///   - minItemWidth: The minimum item width in points. Negative values clamp to `0`.
    ///   - contentInset: The horizontal edge inset in points. Negative values clamp to `0`.
    ///   - backgroundColor: The tab bar background color.
    public init(
        selectedFont: UIFont = .systemFont(ofSize: 16, weight: .semibold),
        unselectedFont: UIFont = .systemFont(ofSize: 16, weight: .regular),
        selectedColor: UIColor = .label,
        unselectedColor: UIColor = .secondaryLabel,
        indicatorColor: UIColor = .systemBlue,
        indicatorHeight: CGFloat = 3,
        indicatorWidthRatio: CGFloat = 0.6,
        itemSpacing: CGFloat = 24,
        minItemWidth: CGFloat = 44,
        contentInset: CGFloat = 16,
        backgroundColor: UIColor = .systemBackground
    ) {
        self.selectedFont = selectedFont
        self.unselectedFont = unselectedFont
        self.selectedColor = selectedColor
        self.unselectedColor = unselectedColor
        self.indicatorColor = indicatorColor
        self.indicatorHeight = max(0, indicatorHeight)
        self.indicatorWidthRatio = PagingMath.clamp(indicatorWidthRatio, 0, 1)
        self.itemSpacing = max(0, itemSpacing)
        self.minItemWidth = max(0, minItemWidth)
        self.contentInset = max(0, contentInset)
        self.backgroundColor = backgroundColor
    }
}
#endif
