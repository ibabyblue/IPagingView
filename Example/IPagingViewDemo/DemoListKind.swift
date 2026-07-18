//
//  DemoListKind.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

/// The two list ownership models demonstrated by every Example scenario.
enum DemoListKind {
    /// A page implemented by a standalone `UIView`.
    case uiView
    /// A page implemented by a contained `UIViewController`.
    case viewController

    /// A display name for the implementation selector.
    var title: String {
        switch self {
        case .uiView: return "UIView"
        case .viewController: return "UIViewController"
        }
    }

    /// A value indicating whether the paging engine must manage child containment.
    var usesViewControllerContainment: Bool {
        self == .viewController
    }

    /// Creates a list delegate using this ownership model.
    ///
    /// - Parameters:
    ///   - title: The name rendered by the list rows.
    ///   - accent: The color used by row markers.
    ///   - rowCount: The initial number of rows.
    ///   - enablesRefresh: Whether to install refresh and incremental loading behavior.
    /// - Returns: A stable list object for a paging scenario.
    func makeList(title: String,
                  accent: UIColor,
                  rowCount: Int = 30,
                  enablesRefresh: Bool = false) -> IPagingListViewDelegate {
        switch self {
        case .uiView:
            return DemoListView(title: title, accent: accent, rowCount: rowCount, enablesRefresh: enablesRefresh)
        case .viewController:
            return DemoListViewController(title: title, accent: accent, rowCount: rowCount, enablesRefresh: enablesRefresh)
        }
    }
}
