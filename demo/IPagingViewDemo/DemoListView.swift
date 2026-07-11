//
//  DemoListView.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// 纯 `UIView` 列表示例：不需要 `parentViewController`，直接实现 `IPagingListViewDelegate`。
final class DemoListView: UIView {

    private let listTitle: String
    private let accent: UIColor
    private let enablesRefresh: Bool

    private var rowCount: Int
    private var loadingMore = false

    private let tableView = UITableView(frame: .zero, style: .plain)
    private static let cellID = "DemoViewListCell"

    init(title: String, accent: UIColor, rowCount: Int = 30, enablesRefresh: Bool = false) {
        self.listTitle = title
        self.accent = accent
        self.rowCount = rowCount
        self.enablesRefresh = enablesRefresh
        super.init(frame: .zero)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        tableView.frame = bounds
    }

    private func setup() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(DemoViewListCell.self, forCellReuseIdentifier: Self.cellID)
        tableView.rowHeight = 64
        tableView.estimatedRowHeight = 0
        if enablesRefresh {
            let control = UIRefreshControl()
            control.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
            tableView.refreshControl = control
        }
        addSubview(tableView)
    }

    @objc private func handleRefresh() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { return }
            self.rowCount = 30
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

extension DemoListView: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rowCount }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath) as! DemoViewListCell
        cell.configure(title: "\(listTitle) · 第 \(indexPath.row + 1) 条",
                       subtitle: "纯 UIView 列表：无需 child view controller containment",
                       accent: accent)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if enablesRefresh, indexPath.row >= rowCount - 1 { loadMore() }
    }
}

// MARK: - IPagingListViewDelegate

extension DemoListView: IPagingListViewDelegate {

    func listView() -> UIView { self }
    func listScrollView() -> UIScrollView { tableView }
    func listViewDidAppear(at index: Int) {
        print("[IPagingViewDemo][UIView] \(listTitle) listViewDidAppear index=\(index)")
    }

    func listViewDidDisappear(at index: Int) {
        print("[IPagingViewDemo][UIView] \(listTitle) listViewDidDisappear index=\(index)")
    }
}

private final class DemoViewListCell: UITableViewCell {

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
