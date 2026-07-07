//
//  SmoothPagingDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// Smooth 版示例：`UIViewController` 列表 + `parentViewController`，并展示连续滚动体验。
final class SmoothPagingDemoVC: UIViewController {

    private let listKind: DemoListKind
    private lazy var lists = [
        listKind.makeList(title: "推荐", accent: .systemBlue),
        listKind.makeList(title: "热门", accent: .systemOrange),
        listKind.makeList(title: "最新", accent: .systemGreen),
    ]

    init(listKind: DemoListKind) {
        self.listKind = listKind
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "Smooth 版 + \(listKind.title) 列表")
        let tabBar = IPagingTabBar(titles: ["推荐", "热门", "最新"])

        let configure: (IPagingConfigurator) -> Void = { [lists] make in
            make.header(header, height: 200)
            make.pin(tabBar, height: 44)
            make.lists(lists)
        }
        let paging: UIView = listKind.usesViewControllerContainment
            ? IPagingSmoothView(parentViewController: self, configure: configure)
            : IPagingSmoothView(configure: configure)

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
