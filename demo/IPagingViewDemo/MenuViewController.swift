//
//  MenuViewController.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit

/// Demo 入口：列出全部示例场景，点击进入。
final class MenuViewController: UITableViewController {

    private struct Demo {
        let title: String
        let subtitle: String
        let make: () -> UIViewController
    }

    private let demos: [Demo] = [
        Demo(title: "经典悬停",
             subtitle: "header 滑出 + tab 条悬停，从顶部上滑会停在 pin 处",
             make: { ClassicPagingDemoVC() }),
        Demo(title: "Smooth 连续滚动",
             subtitle: "淘宝式：从 header 顶部用力上滑，列表连续滚动不卡停",
             make: { SmoothPagingDemoVC() }),
        Demo(title: "自定义 Pin 视图",
             subtitle: "pin 传入自定义控件（非内置 tab 条），演示 bring-your-own",
             make: { CustomPinDemoVC() }),
        Demo(title: "列表下拉刷新 / 上拉加载",
             subtitle: "Smooth 版天然支持内层列表刷新，无需单独的刷新变体",
             make: { RefreshListDemoVC() }),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "IPagingView"
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 72
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "Cell")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        demos.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "Cell", for: indexPath)
        let demo = demos[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = demo.title
        content.secondaryText = demo.subtitle
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let demo = demos[indexPath.row]
        let vc = demo.make()
        vc.title = demo.title
        navigationController?.pushViewController(vc, animated: true)
    }
}
