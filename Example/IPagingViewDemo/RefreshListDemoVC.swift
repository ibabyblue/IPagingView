//
//  RefreshListDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// Demonstrates inner pull-to-refresh and incremental loading with the smooth engine.
///
/// Smooth scrolling lets each list own its vertical gesture, so its refresh
/// control activates naturally while the shared header remains coordinated.
final class RefreshListDemoVC: UIViewController {

    /// The list ownership model selected by the Example menu.
    private let listKind: DemoListKind
    /// The stable refresh-enabled lists retained for this scenario.
    private lazy var lists = [
        listKind.makeList(title: "推荐", accent: .systemBlue, enablesRefresh: true),
        listKind.makeList(title: "关注", accent: .systemPink, enablesRefresh: true),
        listKind.makeList(title: "附近", accent: .systemGreen, enablesRefresh: true),
    ]

    /// Creates the refresh scenario for a list ownership model.
    ///
    /// - Parameter listKind: The list ownership model to demonstrate.
    init(listKind: DemoListKind) {
        self.listKind = listKind
        super.init(nibName: nil, bundle: nil)
    }

    /// Unavailable because the Example builds this controller programmatically.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Builds and constrains the smooth refresh paging interface.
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
