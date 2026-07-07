//
//  RefreshListDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// 列表刷新示例：内层列表带下拉刷新 + 上拉加载。
///
/// 采用 Smooth 版——因为它的 header 借位在列表自身的滚动里，列表在顶部下拉时能自然触发刷新，
/// 无需像 JXPagingView 那样另设一个 `JXPagingListRefreshView` 变体。
final class RefreshListDemoVC: UIViewController {

    private let listKind: DemoListKind
    private lazy var lists = [
        listKind.makeList(title: "推荐", accent: .systemBlue, enablesRefresh: true),
        listKind.makeList(title: "关注", accent: .systemPink, enablesRefresh: true),
        listKind.makeList(title: "附近", accent: .systemGreen, enablesRefresh: true),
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

        let header = DemoHeaderView(subtitle: "下拉刷新 + \(listKind.title) 列表")
        let tabBar = IPagingTabBar(titles: ["推荐", "关注", "附近"])

        let configure: (IPagingConfigurator) -> Void = { [lists] make in
            make.header(header, height: 180)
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
