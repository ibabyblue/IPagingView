//
//  DemoListViewController.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// A controller-backed list that demonstrates automatic UIKit child containment.
///
/// The list returns its root view and vertical scroll view without forwarding
/// scroll callbacks to the paging engine.
final class DemoListViewController: UIViewController {

    /// The label prefix displayed by every row.
    private let listTitle: String
    /// The accent color displayed by every row.
    private let accent: UIColor
    /// A value indicating whether refresh and incremental loading are enabled.
    private let enablesRefresh: Bool

    /// The current number of simulated rows.
    private var rowCount: Int
    /// A value that prevents overlapping incremental loads.
    private var loadingMore = false

    /// The vertical scroll view coordinated by the paging engine.
    private let tableView = UITableView(frame: .zero, style: .plain)
    /// The reuse identifier for controller-backed list cells.
    private static let cellID = "DemoCell"

    /// Creates a configurable controller-backed Example list.
    ///
    /// - Parameters:
    ///   - title: The label prefix displayed by rows.
    ///   - accent: The marker color displayed by rows.
    ///   - rowCount: The initial number of simulated rows.
    ///   - enablesRefresh: Whether to install refresh and incremental loading behavior.
    init(title: String, accent: UIColor, rowCount: Int = 30, enablesRefresh: Bool = false) {
        self.listTitle = title
        self.accent = accent
        self.rowCount = rowCount
        self.enablesRefresh = enablesRefresh
        super.init(nibName: nil, bundle: nil)
    }

    /// Unavailable because the Example builds this controller programmatically.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Installs the table view as the controller's stable root view.
    override func loadView() {
        view = tableView
    }

    /// Configures the table view and optional refresh control after loading.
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

    /// Simulates refreshing the list back to its initial row count.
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

    /// Simulates appending another page of rows.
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

/// Supplies and handles the controller-backed list's table rows.
extension DemoListViewController: UITableViewDataSource, UITableViewDelegate {

    /// Returns the current number of simulated rows.
    ///
    /// - Parameters:
    ///   - tableView: The list table view.
    ///   - section: The requested section.
    /// - Returns: The current row count.
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rowCount }

    /// Configures a fixed-height Example row.
    ///
    /// - Parameters:
    ///   - tableView: The list table view.
    ///   - indexPath: The row being displayed.
    /// - Returns: A configured reusable cell.
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath) as! DemoCell
        cell.configure(title: "\(listTitle) · 第 \(indexPath.row + 1) 条",
                       subtitle: "点击一次即可响应（已规避经典版双击问题）",
                       accent: accent)
        return cell
    }

    /// Presents an alert for the selected row.
    ///
    /// - Parameters:
    ///   - tableView: The list table view.
    ///   - indexPath: The selected row.
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let alert = UIAlertController(title: listTitle,
                                      message: "选中第 \(indexPath.row + 1) 条",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default))
        present(alert, animated: true)
    }

    /// Starts incremental loading when the final row becomes visible.
    ///
    /// - Parameters:
    ///   - tableView: The list table view.
    ///   - cell: The cell about to become visible.
    ///   - indexPath: The cell's row.
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if enablesRefresh, indexPath.row >= rowCount - 1 { loadMore() }
    }
}

// MARK: - 固定行高 Cell

/// A fixed-height row used by controller-backed Example lists.
private final class DemoCell: UITableViewCell {

    /// The colored row marker.
    private let dot = UIView()
    /// The row's primary label.
    private let titleLabel = UILabel()
    /// The row's supporting label.
    private let subtitleLabel = UILabel()

    /// Creates and lays out the row's reusable subviews.
    ///
    /// - Parameters:
    ///   - style: The table-cell style.
    ///   - reuseIdentifier: The cell's reuse identifier.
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

    /// Unavailable because the Example builds this cell programmatically.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Applies row text and marker color.
    ///
    /// - Parameters:
    ///   - title: The primary row text.
    ///   - subtitle: The supporting row text.
    ///   - accent: The marker color.
    func configure(title: String, subtitle: String, accent: UIColor) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        dot.backgroundColor = accent
    }
}

// MARK: - IPagingListViewDelegate

/// Exposes the controller-backed list to IPagingView.
extension DemoListViewController: IPagingListViewDelegate {
    /// Returns the controller's stable root view, loading it when necessary.
    ///
    /// - Returns: The controller's root view.
    func listView() -> UIView { view }
    /// Returns the stable vertical table view, loading the view hierarchy first.
    ///
    /// - Returns: The list's table view.
    func listScrollView() -> UIScrollView {
        _ = view // 确保视图已加载
        return tableView
    }

    /// Logs when this controller-backed list becomes the settled page.
    ///
    /// - Parameter index: The selected page index.
    func listViewDidAppear(at index: Int) {
        print("[IPagingViewDemo][UIViewController] \(listTitle) listViewDidAppear index=\(index)")
    }

    /// Logs when this controller-backed list stops being the settled page.
    ///
    /// - Parameter index: The previous page index.
    func listViewDidDisappear(at index: Int) {
        print("[IPagingViewDemo][UIViewController] \(listTitle) listViewDidDisappear index=\(index)")
    }
}
