//
//  MenuViewController.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit

/// Lists every Example scenario for view-backed and controller-backed pages.
final class MenuViewController: UITableViewController {

    /// Describes one selectable paging scenario.
    private struct Demo {
        /// The primary scenario name.
        let title: String
        /// Produces implementation-specific supporting text.
        let subtitle: (DemoListKind) -> String
        /// Creates the destination for a selected list implementation.
        let make: (DemoListKind) -> UIViewController
    }

    /// The list implementation selected by the segmented control.
    private var listKind: DemoListKind = .uiView

    /// The complete catalog shared by both list implementations.
    private let demos: [Demo] = [
        Demo(title: "经典悬停",
             subtitle: { "\($0.title) 列表：header 滑出 + tab 条悬停" },
             make: { ClassicPagingDemoVC(listKind: $0) }),
        Demo(title: "Smooth 连续滚动",
             subtitle: { "\($0.title) 列表：从 header 顶部用力上滑，列表连续滚动不卡停" },
             make: { SmoothPagingDemoVC(listKind: $0) }),
        Demo(title: "自定义 Pin 视图",
             subtitle: { "\($0.title) 列表：pin 传入自定义 UISegmentedControl" },
             make: { CustomPinDemoVC(listKind: $0) }),
        Demo(title: "列表下拉刷新 / 上拉加载",
             subtitle: { "\($0.title) 列表：Smooth 版支持内层列表刷新" },
             make: { RefreshListDemoVC(listKind: $0) }),
    ]

    /// Configures the scenario table and list-implementation selector.
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "IPagingView"
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 72
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "Cell")
        let segmented = UISegmentedControl(items: [DemoListKind.uiView.title, DemoListKind.viewController.title])
        segmented.selectedSegmentIndex = 0
        segmented.addTarget(self, action: #selector(listKindChanged), for: .valueChanged)
        navigationItem.titleView = segmented
    }

    /// Returns the number of scenarios in the catalog.
    ///
    /// - Parameters:
    ///   - tableView: The menu table view.
    ///   - section: The requested section.
    /// - Returns: The number of available scenarios.
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        demos.count
    }

    /// Configures a menu row for its scenario and current list implementation.
    ///
    /// - Parameters:
    ///   - tableView: The menu table view.
    ///   - indexPath: The row being displayed.
    /// - Returns: A configured scenario cell.
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "Cell", for: indexPath)
        let demo = demos[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = demo.title
        content.secondaryText = demo.subtitle(listKind)
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    /// Opens the selected scenario using the current list implementation.
    ///
    /// - Parameters:
    ///   - tableView: The menu table view.
    ///   - indexPath: The selected scenario row.
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let demo = demos[indexPath.row]
        let vc = demo.make(listKind)
        vc.title = demo.title
        vc.navigationItem.largeTitleDisplayMode = .never
        navigationController?.pushViewController(vc, animated: true)
    }

    /// Updates the list implementation and refreshes scenario descriptions.
    ///
    /// - Parameter sender: The segmented control choosing the implementation.
    @objc private func listKindChanged(_ sender: UISegmentedControl) {
        listKind = sender.selectedSegmentIndex == 0 ? .uiView : .viewController
        tableView.reloadData()
    }
}
