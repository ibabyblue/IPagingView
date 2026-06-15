//
//  ClassicPagingDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// 经典版示例：header + 内置 tab 条 + 3 个列表。
final class ClassicPagingDemoVC: UIViewController {

    private let lists = [
        DemoListViewController(title: "推荐", accent: .systemBlue),
        DemoListViewController(title: "热门", accent: .systemOrange),
        DemoListViewController(title: "最新", accent: .systemGreen),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "经典版：从顶部上滑，header 滑出后 tab 条悬停 ↑")
        let tabBar = IPagingTabBar(titles: ["推荐", "热门", "最新"])

        let paging = IPagingView { make in
            make.header(header, height: 200)
            make.pin(tabBar, height: 44)
            make.lists(lists)
        }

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
