//
//  DemoHeaderView.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit

/// 示例 header：一张带渐变背景的个人资料卡，用来演示"可滑出的 header"。
final class DemoHeaderView: UIView {

    private let gradient = CAGradientLayer()
    private let avatar = UILabel()
    private let nameLabel = UILabel()
    private let bioLabel = UILabel()

    init(title: String = "IPagingView", subtitle: String = "header 会随列表上滑而滑出 ↑") {
        super.init(frame: .zero)
        gradient.colors = [UIColor.systemIndigo.cgColor, UIColor.systemPurple.cgColor]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradient)

        avatar.text = "🐳"
        avatar.font = .systemFont(ofSize: 44)
        avatar.textAlignment = .center
        avatar.backgroundColor = UIColor.white.withAlphaComponent(0.25)
        avatar.layer.cornerRadius = 36
        avatar.layer.masksToBounds = true

        nameLabel.text = title
        nameLabel.font = .systemFont(ofSize: 22, weight: .bold)
        nameLabel.textColor = .white

        bioLabel.text = subtitle
        bioLabel.font = .systemFont(ofSize: 14)
        bioLabel.textColor = UIColor.white.withAlphaComponent(0.85)
        bioLabel.numberOfLines = 0

        [avatar, nameLabel, bioLabel].forEach { addSubview($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        avatar.frame = CGRect(x: 20, y: 28, width: 72, height: 72)
        nameLabel.frame = CGRect(x: 108, y: 40, width: bounds.width - 128, height: 28)
        bioLabel.frame = CGRect(x: 108, y: 70, width: bounds.width - 128, height: 40)
    }
}
