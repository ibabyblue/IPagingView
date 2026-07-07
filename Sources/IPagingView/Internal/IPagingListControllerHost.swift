//
//  IPagingListControllerHost.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// 管理列表 `UIViewController` 的 parent/child 关系；纯 `UIView` 列表不会产生任何副作用。
@MainActor
final class IPagingListControllerHost {

    weak var parentViewController: UIViewController?
    private var hostedControllers: [ObjectIdentifier: UIViewController] = [:]

    init(parentViewController: UIViewController? = nil) {
        self.parentViewController = parentViewController
    }

    func attach(_ list: IPagingListViewDelegate) {
        guard let parentViewController,
              let controller = list.listViewController() else { return }

        let id = ObjectIdentifier(controller)
        guard hostedControllers[id] == nil else { return }

        if controller.parent === parentViewController {
            hostedControllers[id] = controller
            return
        }

        assert(controller.parent == nil,
               "IPagingView list view controller already has a parent. Do not reuse the same list controller in another container.")
        guard controller.parent == nil else { return }

        parentViewController.addChild(controller)
        hostedControllers[id] = controller
    }

    func didInstallView(for list: IPagingListViewDelegate) {
        guard let parentViewController,
              let controller = list.listViewController(),
              hostedControllers[ObjectIdentifier(controller)] === controller,
              controller.parent === parentViewController else { return }
        controller.didMove(toParent: parentViewController)
    }

    func detach(_ list: IPagingListViewDelegate) {
        guard let controller = list.listViewController() else { return }
        detach(controller)
    }

    func detachAll() {
        for (_, controller) in hostedControllers {
            detach(controller)
        }
    }

    private func detach(_ controller: UIViewController) {
        let id = ObjectIdentifier(controller)
        guard hostedControllers[id] === controller else { return }
        hostedControllers[id] = nil
        controller.willMove(toParent: nil)
        controller.view.removeFromSuperview()
        controller.removeFromParent()
    }
}
#endif
