//
//  CustomPinDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// 自定义 pin 示例：pin 传入一个自定义控件（基于 `UISegmentedControl`）。
/// 只要实现 `IPagingPinView` 协议，自定义 pin 即可与分页双向联动。
final class CustomPinDemoVC: UIViewController {

    private let listKind: DemoListKind
    private let titles = ["全部", "图文", "视频", "音频"]
    private lazy var lists = titles.enumerated().map { index, title in
        listKind.makeList(title: title, accent: Self.accents[index % Self.accents.count])
    }
    private static let accents: [UIColor] = [.systemRed, .systemTeal, .systemPurple, .systemBrown]

    init(listKind: DemoListKind) {
        self.listKind = listKind
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "自定义 pin + \(listKind.title) 列表")
        let pin = SegmentedPinView(titles: titles)

        let configure: (IPagingConfigurator) -> Void = { [lists] make in
            make.header(header, height: 180)
            make.pin(pin, height: 52)
            make.lists(lists)
        }
        let paging: UIView = listKind.usesViewControllerContainment
            ? IPagingView(parentViewController: self, configure: configure)
            : IPagingView(configure: configure)

        paging.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(paging)
        NSLayoutConstraint.activate([
            paging.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            paging.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            paging.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            paging.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}

/// 自定义悬停 pin：用 `UISegmentedControl` 实现，遵循 `IPagingPinView` 获得联动能力。
final class SegmentedPinView: UIView, IPagingPinView {

    var onPagingSelect: ((Int) -> Void)?

    private let segmented: UISegmentedControl

    init(titles: [String]) {
        segmented = UISegmentedControl(items: titles)
        super.init(frame: .zero)
        backgroundColor = .systemBackground
        segmented.selectedSegmentIndex = 0
        segmented.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
        addSubview(segmented)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        segmented.frame = bounds.insetBy(dx: 12, dy: 8)
    }

    @objc private func valueChanged() {
        onPagingSelect?(segmented.selectedSegmentIndex)
    }

    // 分页横向滚动时，按进度把选中态吸附到最近一页。
    func pagingDidScroll(toProgress progress: CGFloat) {
        let index = Int(progress.rounded())
        if segmented.selectedSegmentIndex != index {
            segmented.selectedSegmentIndex = index
        }
    }
}
