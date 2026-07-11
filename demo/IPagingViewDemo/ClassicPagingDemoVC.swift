//
//  ClassicPagingDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// 经典版示例：纯 `UIView` 列表 + 旧初始化方式，不需要 child view controller containment。
final class ClassicPagingDemoVC: UIViewController {

    private let listKind: DemoListKind
    private static let tabs: [(title: String, accent: UIColor)] = [
        ("推荐", .systemBlue),
        ("热门", .systemOrange),
        ("最新", .systemGreen),
        ("关注", .systemPink),
        ("附近", .systemTeal),
        ("视频", .systemPurple),
    ]
    private lazy var lists = Self.tabs.map { tab in
        listKind.makeList(title: tab.title, accent: tab.accent)
    }

    init(listKind: DemoListKind) {
        self.listKind = listKind
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "经典版 + \(listKind.title) 列表")
        let tabBar = IPagingTabBar(titles: Self.tabs.map(\.title))

        let configure: (IPagingConfigurator) -> Void = { [lists] make in
            make.header(header, height: 200)
            make.pin(tabBar, height: 44)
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
