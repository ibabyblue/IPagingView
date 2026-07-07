//
//  IPagingTabBar.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 内置的轻量分段 tab 条，作为分页的悬停 pin 视图使用。
///
/// - 点击某个标题会驱动分页内容切换到对应页；
/// - 分页横向滚动时，底部指示器与文字高亮会"跟手"连续过渡；
/// - 标题超出宽度时自动横向滚动，并保持当前项可见。
///
/// 它实现了 `IPagingPinView`，传给 `IPagingConfigurator.pin(_:height:)` 即可自动联动。
public final class IPagingTabBar: UIView, IPagingPinView {

    // MARK: - Public

    /// 用户选中某页时回调（一般由分页容器注入接管，无需手动设置）。
    public var onPagingSelect: ((Int) -> Void)?

    private let titles: [String]
    private let style: IPagingTabBarStyle

    public init(titles: [String], style: IPagingTabBarStyle = .init()) {
        self.titles = titles
        self.style = style
        super.init(frame: .zero)
        backgroundColor = style.backgroundColor
        setup()
    }

    var itemCount: Int { titles.count }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Subviews

    private let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.showsHorizontalScrollIndicator = false
        sv.showsVerticalScrollIndicator = false
        sv.bounces = false
        sv.contentInsetAdjustmentBehavior = .never
        return sv
    }()

    private let indicator = UIView()
    private var labels: [UILabel] = []
    private var itemFrames: [CGRect] = []

    /// 当前连续进度，layoutSubviews 后用于复位指示器。
    private var progress: CGFloat = 0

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

    public func pagingDidScroll(toProgress progress: CGFloat) {
        self.progress = progress
        applyProgress(progress, animated: false)
    }

    // MARK: - Interaction

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag else { return }
        onPagingSelect?(index)
    }

    // MARK: - Progress 驱动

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

    /// 让指示器中心尽量保持在可视区域中部，实现 tab 条自动横向滚动。
    private func keepVisible(centerX: CGFloat) {
        let halfWidth = scrollView.bounds.width / 2
        let maxOffsetX = max(0, scrollView.contentSize.width - scrollView.bounds.width)
        let targetX = PagingMath.clamp(centerX - halfWidth, 0, maxOffsetX)
        scrollView.setContentOffset(CGPoint(x: targetX, y: 0), animated: false)
    }

    // MARK: - 数值辅助

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * PagingMath.clamp(t, 0, 1)
    }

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
