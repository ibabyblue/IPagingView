//
//  DemoListViewController.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// 可复用的示例列表：内部是一个 `UITableView`，实现 `IPagingListViewDelegate` 即可接入分页。
///
/// 这演示了"列表"如何接入：只需返回列表视图与其内部滚动视图，无需写任何滚动转发样板。
final class DemoListViewController: UIViewController {

    private let listTitle: String
    private let accent: UIColor
    private let enablesRefresh: Bool

    private var rowCount: Int
    private var loadingMore = false

    private let tableView = UITableView(frame: .zero, style: .plain)
    private static let cellID = "DemoCell"

    init(title: String, accent: UIColor, rowCount: Int = 30, enablesRefresh: Bool = false) {
        self.listTitle = title
        self.accent = accent
        self.rowCount = rowCount
        self.enablesRefresh = enablesRefresh
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // 让 view 直接就是 tableView，便于作为列表视图返回。
    override func loadView() {
        view = tableView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(DemoCell.self, forCellReuseIdentifier: Self.cellID)
        // 固定行高 + 关闭估算：避免自适应 cell 在大 contentInset 下的行距抖动。
        tableView.rowHeight = 64
        tableView.estimatedRowHeight = 0

        if enablesRefresh {
            let control = UIRefreshControl()
            control.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
            tableView.refreshControl = control
        }
    }

    // MARK: - 模拟刷新 / 加载更多

    @objc private func handleRefresh() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { return }
            self.rowCount = 30
            // 先结束刷新，再用无动画方式刷新数据，避免首行重建时的闪动。
            self.tableView.refreshControl?.endRefreshing()
            UIView.performWithoutAnimation {
                self.tableView.reloadData()
            }
        }
    }

    private func loadMore() {
        guard !loadingMore, rowCount < 90 else { return }
        loadingMore = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self else { return }
            self.rowCount += 15
            self.tableView.reloadData()
            self.loadingMore = false
        }
    }
}

// MARK: - UITableViewDataSource / Delegate

extension DemoListViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rowCount }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath) as! DemoCell
        cell.configure(title: "\(listTitle) · 第 \(indexPath.row + 1) 条",
                       subtitle: "点击一次即可响应（已规避经典版双击问题）",
                       accent: accent)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let alert = UIAlertController(title: listTitle,
                                      message: "选中第 \(indexPath.row + 1) 条",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default))
        present(alert, animated: true)
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if enablesRefresh, indexPath.row >= rowCount - 1 { loadMore() }
    }
}

// MARK: - 固定行高 Cell

/// 固定行高的示例 cell（圆点 + 标题 + 副标题），不自适应高度，渲染稳定。
private final class DemoCell: UITableViewCell {

    private let dot = UIView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        dot.layer.cornerRadius = 5
        titleLabel.font = .systemFont(ofSize: 16, weight: .medium)
        subtitleLabel.font = .systemFont(ofSize: 12)
        subtitleLabel.textColor = .secondaryLabel
        [dot, titleLabel, subtitleLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }
        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            dot.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 12),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 14),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, subtitle: String, accent: UIColor) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        dot.backgroundColor = accent
    }
}

// MARK: - IPagingListViewDelegate

extension DemoListViewController: IPagingListViewDelegate {
    // 返回 `view` 会触发 loadView/viewDidLoad（本类中 view 即 tableView），确保数据源已就绪。
    func listView() -> UIView { view }
    func listScrollView() -> UIScrollView {
        _ = view // 确保视图已加载
        return tableView
    }

    func listViewDidAppear(at index: Int) {
        print("[IPagingViewDemo][UIViewController] \(listTitle) listViewDidAppear index=\(index)")
    }

    func listViewDidDisappear(at index: Int) {
        print("[IPagingViewDemo][UIViewController] \(listTitle) listViewDidDisappear index=\(index)")
    }
}
