//
//  CustomPinDemoVC.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// Demonstrates a custom `UISegmentedControl` pin with two-way paging synchronization.
final class CustomPinDemoVC: UIViewController {

    /// The list ownership model selected by the Example menu.
    private let listKind: DemoListKind
    /// The titles shared by the custom pin and list pages.
    private let titles = ["全部", "图文", "视频", "音频"]
    /// The stable list objects retained for this scenario.
    private lazy var lists = titles.enumerated().map { index, title in
        listKind.makeList(title: title, accent: Self.accents[index % Self.accents.count])
    }
    /// The accent palette used by custom-pin lists.
    private static let accents: [UIColor] = [.systemRed, .systemTeal, .systemPurple, .systemBrown]

    /// Creates the custom-pin scenario for a list ownership model.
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

    /// Builds and constrains the classic paging interface with a custom pin.
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let header = DemoHeaderView(subtitle: "自定义 pin + \(listKind.title) 列表")
        let pin = SegmentedPinView(titles: titles)

        let configure: (IPagingConfigurator) -> Void = { [lists] make in
            make.header(header, height: 180)
            make.pin(pin, height: 52)
            make.lists(lists)
        }
        let paging: UIView = listKind.usesViewControllerContainment
            ? IPagingView(parentViewController: self, configure: configure)
            : IPagingView(configure: configure)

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

/// A segmented custom pin that adopts `IPagingPinView` for bidirectional updates.
final class SegmentedPinView: UIView, IPagingPinView {

    /// A closure the paging engine installs to receive user selection.
    var onPagingSelect: ((Int) -> Void)?

    /// The segmented control that renders and changes selection.
    private let segmented: UISegmentedControl

    /// Creates a segmented pin with one item for each list page.
    ///
    /// - Parameter titles: The titles displayed in page order.
    init(titles: [String]) {
        segmented = UISegmentedControl(items: titles)
        super.init(frame: .zero)
        backgroundColor = .systemBackground
        segmented.selectedSegmentIndex = 0
        segmented.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
        addSubview(segmented)
    }

    /// Unavailable because the Example builds this view programmatically.
    ///
    /// - Parameter coder: The decoder supplied by UIKit.
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Insets the segmented control within the pin's bounds.
    override func layoutSubviews() {
        super.layoutSubviews()
        segmented.frame = bounds.insetBy(dx: 12, dy: 8)
    }

    /// Forwards direct user selection to the paging engine.
    @objc private func valueChanged() {
        onPagingSelect?(segmented.selectedSegmentIndex)
    }

    /// Renders horizontal paging progress by selecting the nearest page.
    ///
    /// - Parameter progress: The fractional horizontal page position.
    func pagingDidScroll(toProgress progress: CGFloat) {
        let index = Int(progress.rounded())
        if segmented.selectedSegmentIndex != index {
            segmented.selectedSegmentIndex = index
        }
    }
}
