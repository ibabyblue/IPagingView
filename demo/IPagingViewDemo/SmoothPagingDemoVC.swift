//
//  SmoothPagingDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// Smooth 版示例：与经典版相同的内容，但从 header 顶部用力上滑时列表连续滚动、不在 pin 处停顿。
final class SmoothPagingDemoVC: UIViewController {

    private let lists = [
        DemoListViewController(title: "推荐", accent: .systemBlue),
        DemoListViewController(title: "热门", accent: .systemOrange),
        DemoListViewController(title: "最新", accent: .systemGreen),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "Smooth 版：用力上滑会连续滚动进列表，不卡停 ↑")
        let tabBar = IPagingTabBar(titles: ["推荐", "热门", "最新"])

        let paging = IPagingSmoothView { make in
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
