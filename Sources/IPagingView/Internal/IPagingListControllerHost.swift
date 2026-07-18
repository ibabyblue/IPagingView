//
//  IPagingListControllerHost.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Manages UIKit child containment for controller-backed paging lists.
///
/// View-backed lists produce no containment side effects.
@MainActor
final class IPagingListControllerHost {

#if DEBUG
    /// Reports controller-backed list misuse in debug builds.
    static var issueReporter: (String) -> Void = { assertionFailure($0) }
#endif

    /// The parent controller that owns hosted list controllers.
    weak var parentViewController: UIViewController?
    /// Controllers currently attached through this host, keyed by object identity.
    private var hostedControllers: [ObjectIdentifier: UIViewController] = [:]

    /// Creates a controller host.
    ///
    /// - Parameter parentViewController: The parent used for UIKit containment,
    ///   or `nil` for a view-only paging container.
    init(parentViewController: UIViewController? = nil) {
        self.parentViewController = parentViewController
    }

    /// Begins containment for a controller-backed list.
    ///
    /// Existing containment under the configured parent is adopted. Reusing a
    /// controller owned by another parent is rejected.
    ///
    /// - Parameter list: The list whose optional controller should be attached.
    func attach(_ list: IPagingListViewDelegate) {
        guard let controller = list.listViewController() else { return }
        guard let parentViewController else {
#if DEBUG
            Self.issueReporter("IPagingView list backed by UIViewController requires init(parentViewController:configure:) so UIKit child containment can be managed.")
#endif
            return
        }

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

    /// Completes containment after a list view has entered the view hierarchy.
    ///
    /// - Parameter list: The installed list whose controller receives `didMove`.
    func didInstallView(for list: IPagingListViewDelegate) {
        guard let parentViewController,
              let controller = list.listViewController(),
              hostedControllers[ObjectIdentifier(controller)] === controller,
              controller.parent === parentViewController else { return }
        controller.didMove(toParent: parentViewController)
    }

    /// Detaches a controller-backed list if it is hosted here.
    ///
    /// - Parameter list: The list whose optional controller should be detached.
    func detach(_ list: IPagingListViewDelegate) {
        guard let controller = list.listViewController() else { return }
        detach(controller)
    }

    /// Detaches every controller currently owned by this host.
    func detachAll() {
        for (_, controller) in hostedControllers {
            detach(controller)
        }
    }

    /// Completes UIKit removal for one hosted controller.
    ///
    /// - Parameter controller: The hosted child controller to detach.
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
