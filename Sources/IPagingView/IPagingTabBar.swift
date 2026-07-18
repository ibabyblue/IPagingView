//
//  IPagingTabBar.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// A lightweight, horizontally scrollable tab bar for use as a paging pin.
///
/// Taps select a page, while horizontal paging continuously interpolates the
/// indicator and label colors. When titles exceed the available width, the tab
/// bar scrolls automatically to keep the active indicator visible.
public final class IPagingTabBar: UIView, IPagingPinView {

    // MARK: - Public

    /// The callback invoked when the user selects a tab index.
    ///
    /// A paging container normally installs this callback automatically.
    public var onPagingSelect: ((Int) -> Void)?

    /// The immutable titles displayed in page order.
    private let titles: [String]
    /// The immutable visual style used to lay out and render the tab bar.
    private let style: IPagingTabBarStyle

    /// Creates a tab bar for a set of page titles.
    ///
    /// - Parameters:
    ///   - titles: Page titles in the same order as the configured lists.
    ///   - style: The fonts, colors, and metrics used by the tab bar.
    public init(titles: [String], style: IPagingTabBarStyle = .init()) {
        self.titles = titles
        self.style = style
        super.init(frame: .zero)
        backgroundColor = style.backgroundColor
        setup()
    }

    /// The number of title items used for configuration assertions.
    var itemCount: Int { titles.count }

    /// Unavailable because the tab bar supports programmatic construction only.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Subviews

    /// The internal scroll view that hosts labels and the indicator.
    private let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.showsHorizontalScrollIndicator = false
        sv.showsVerticalScrollIndicator = false
        sv.bounces = false
        sv.contentInsetAdjustmentBehavior = .never
        return sv
    }()

    /// The bottom indicator that tracks continuous page progress.
    private let indicator = UIView()
    /// The title labels in page order.
    private var labels: [UILabel] = []
    /// The most recently calculated frames for title items.
    private var itemFrames: [CGRect] = []

    /// The last continuous page progress, reapplied after layout.
    private var progress: CGFloat = 0

    /// Builds labels, gestures, and the bottom indicator.
    private func setup() {
        addSubview(scrollView)
        indicator.backgroundColor = style.indicatorColor
        indicator.layer.cornerRadius = style.indicatorHeight / 2
        scrollView.addSubview(indicator)

        for (index, title) in titles.enumerated() {
            let label = UILabel()
            label.text = title
            label.textAlignment = .center
            label.font = style.selectedFont
            label.textColor = style.unselectedColor
            label.isUserInteractionEnabled = true
            label.tag = index
            let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
            label.addGestureRecognizer(tap)
            scrollView.addSubview(label)
            labels.append(label)
        }
    }

    // MARK: - Layout

    /// Measures title items, updates the scroll content size, and reapplies progress.
    public override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        guard !labels.isEmpty else { return }

        // 用 selectedFont 量出每个 item 的宽度，保证选中/未选中时宽度稳定不抖。
        var x = style.contentInset
        var frames: [CGRect] = []
        for label in labels {
            let text = label.text ?? ""
            let textWidth = ceil((text as NSString).size(withAttributes: [.font: style.selectedFont]).width)
            let width = max(textWidth, style.minItemWidth)
            let frame = CGRect(x: x, y: 0, width: width, height: bounds.height)
            label.frame = frame
            frames.append(frame)
            x += width + style.itemSpacing
        }
        itemFrames = frames
        let contentWidth = x - style.itemSpacing + style.contentInset
        scrollView.contentSize = CGSize(width: max(contentWidth, bounds.width), height: bounds.height)

        applyProgress(progress, animated: false)
    }

    // MARK: - IPagingPinView

    /// Applies continuous page progress to the tab bar.
    ///
    /// - Parameter progress: Progress measured in pages.
    public func pagingDidScroll(toProgress progress: CGFloat) {
        self.progress = progress
        applyProgress(progress, animated: false)
    }

    // MARK: - Interaction

    /// Forwards a tapped label's page index to the selection callback.
    ///
    /// - Parameter gesture: The label's tap recognizer.
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag else { return }
        onPagingSelect?(index)
    }

    // MARK: - Progress 驱动

    /// Interpolates the indicator, label appearance, and visible scroll position.
    ///
    /// - Parameters:
    ///   - progress: Continuous page progress.
    ///   - animated: Reserved for callers that may choose animated application.
    private func applyProgress(_ progress: CGFloat, animated: Bool) {
        guard !itemFrames.isEmpty else { return }
        let count = itemFrames.count
        let lo = PagingMath.clamp(Int(progress.rounded(.down)), 0, count - 1)
        let hi = PagingMath.clamp(lo + 1, 0, count - 1)
        let fraction = progress - CGFloat(lo)

        // 指示器：在相邻 item 之间插值。
        let fromFrame = itemFrames[lo]
        let toFrame = itemFrames[hi]
        let centerX = lerp(fromFrame.midX, toFrame.midX, fraction)
        let itemWidth = lerp(fromFrame.width, toFrame.width, fraction)
        let indicatorWidth = max(0, itemWidth * style.indicatorWidthRatio)
        indicator.frame = CGRect(
            x: centerX - indicatorWidth / 2,
            y: bounds.height - style.indicatorHeight,
            width: indicatorWidth,
            height: style.indicatorHeight
        )

        // 文字：按与各 item 的距离做颜色淡入淡出，并在过半时切换字体。
        for (index, label) in labels.enumerated() {
            let weight = max(0, 1 - abs(progress - CGFloat(index)))
            label.textColor = blend(style.unselectedColor, style.selectedColor, weight)
            label.font = weight > 0.5 ? style.selectedFont : style.unselectedFont
        }

        keepVisible(centerX: centerX)
    }

    /// Scrolls horizontally to keep an indicator center near the viewport center.
    ///
    /// - Parameter centerX: The indicator center in scroll-content coordinates.
    private func keepVisible(centerX: CGFloat) {
        let halfWidth = scrollView.bounds.width / 2
        let maxOffsetX = max(0, scrollView.contentSize.width - scrollView.bounds.width)
        let targetX = PagingMath.clamp(centerX - halfWidth, 0, maxOffsetX)
        scrollView.setContentOffset(CGPoint(x: targetX, y: 0), animated: false)
    }

    // MARK: - 数值辅助

    /// Linearly interpolates between two scalar values.
    ///
    /// - Parameters:
    ///   - a: The value at progress `0`.
    ///   - b: The value at progress `1`.
    ///   - t: Interpolation progress, clamped to `0...1`.
    /// - Returns: The interpolated value.
    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * PagingMath.clamp(t, 0, 1)
    }

    /// Linearly blends two RGB colors.
    ///
    /// - Parameters:
    ///   - from: The color at progress `0`.
    ///   - to: The color at progress `1`.
    ///   - t: Blend progress, clamped to `0...1`.
    /// - Returns: The interpolated color.
    private func blend(_ from: UIColor, _ to: UIColor, _ t: CGFloat) -> UIColor {
        let t = PagingMath.clamp(t, 0, 1)
        var fr: CGFloat = 0, fg: CGFloat = 0, fb: CGFloat = 0, fa: CGFloat = 0
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 0
        from.getRed(&fr, green: &fg, blue: &fb, alpha: &fa)
        to.getRed(&tr, green: &tg, blue: &tb, alpha: &ta)
        return UIColor(
            red: fr + (tr - fr) * t,
            green: fg + (tg - fg) * t,
            blue: fb + (tb - fb) * t,
            alpha: fa + (ta - fa) * t
        )
    }
}
#endif
