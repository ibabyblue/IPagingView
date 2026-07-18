//
//  DemoListView.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// A view-backed list that adopts `IPagingListViewDelegate` without controller containment.
final class DemoListView: UIView {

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
    /// The reuse identifier for view-backed list cells.
    private static let cellID = "DemoViewListCell"

    /// Creates a configurable view-backed Example list.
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
        super.init(frame: .zero)
        setup()
    }

    /// Unavailable because the Example builds this list programmatically.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Sizes the table view to fill the list's bounds.
    override func layoutSubviews() {
        super.layoutSubviews()
        tableView.frame = bounds
    }

    /// Configures the table view and optional refresh control.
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

    /// Simulates refreshing the list back to its initial row count.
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

/// Supplies and handles the view-backed list's table rows.
extension DemoListView: UITableViewDataSource, UITableViewDelegate {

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
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellID, for: indexPath) as! DemoViewListCell
        cell.configure(title: "\(listTitle) · 第 \(indexPath.row + 1) 条",
                       subtitle: "纯 UIView 列表：无需 child view controller containment",
                       accent: accent)
        return cell
    }

    /// Clears the row's selected appearance.
    ///
    /// - Parameters:
    ///   - tableView: The list table view.
    ///   - indexPath: The selected row.
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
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

// MARK: - IPagingListViewDelegate

/// Exposes the view-backed list to IPagingView.
extension DemoListView: IPagingListViewDelegate {

    /// Returns this list's stable root view.
    ///
    /// - Returns: `self`.
    func listView() -> UIView { self }
    /// Returns the stable vertical table view coordinated by IPagingView.
    ///
    /// - Returns: The list's table view.
    func listScrollView() -> UIScrollView { tableView }
    /// Logs when this list becomes the settled page.
    ///
    /// - Parameter index: The selected page index.
    func listViewDidAppear(at index: Int) {
        print("[IPagingViewDemo][UIView] \(listTitle) listViewDidAppear index=\(index)")
    }

    /// Logs when this list stops being the settled page.
    ///
    /// - Parameter index: The previous page index.
    func listViewDidDisappear(at index: Int) {
        print("[IPagingViewDemo][UIView] \(listTitle) listViewDidDisappear index=\(index)")
    }
}

/// A fixed-height row used by view-backed Example lists.
private final class DemoViewListCell: UITableViewCell {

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
