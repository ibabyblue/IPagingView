//
//  IPagingTabBarStyle.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 内置 `IPagingTabBar` 的样式配置。
public struct IPagingTabBarStyle {

    /// 选中态字体。
    public var selectedFont: UIFont
    /// 未选中态字体。
    public var unselectedFont: UIFont
    /// 选中态文字颜色。
    public var selectedColor: UIColor
    /// 未选中态文字颜色。
    public var unselectedColor: UIColor
    /// 底部指示器颜色。
    public var indicatorColor: UIColor
    /// 指示器高度。
    public var indicatorHeight: CGFloat
    /// 指示器宽度占单个 item 宽度的比例（0...1）。
    public var indicatorWidthRatio: CGFloat
    /// 相邻 item 之间的间距。
    public var itemSpacing: CGFloat
    /// 单个 item 的最小可点击宽度。
    public var minItemWidth: CGFloat
    /// 左右两端的内边距。
    public var contentInset: CGFloat
    /// tab 条背景色。
    public var backgroundColor: UIColor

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
