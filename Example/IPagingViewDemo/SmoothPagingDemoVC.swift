//
//  SmoothPagingDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// Demonstrates continuous smooth scrolling with either list ownership model.
final class SmoothPagingDemoVC: UIViewController {

    /// The list ownership model selected by the Example menu.
    private let listKind: DemoListKind
    /// The titles and accents used to create matching tabs and lists.
    private static let tabs: [(title: String, accent: UIColor)] = [
        ("推荐", .systemBlue),
        ("热门", .systemOrange),
        ("最新", .systemGreen),
        ("关注", .systemPink),
        ("附近", .systemTeal),
        ("视频", .systemPurple),
    ]
    /// The stable list objects retained for this scenario.
    private lazy var lists = Self.tabs.map { tab in
        listKind.makeList(title: tab.title, accent: tab.accent)
    }

    /// Creates the smooth scenario for a list ownership model.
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

    /// Builds and constrains the smooth paging interface.
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "Smooth 版 + \(listKind.title) 列表")
        let tabBar = IPagingTabBar(titles: Self.tabs.map(\.title))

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
