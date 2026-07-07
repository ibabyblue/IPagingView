//
//  DemoListKind.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit
import IPagingView

enum DemoListKind {
    case uiView
    case viewController

    var title: String {
        switch self {
        case .uiView: return "UIView"
        case .viewController: return "UIViewController"
        }
    }

    var usesViewControllerContainment: Bool {
        self == .viewController
    }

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
