//
//  SceneDelegate.swift
//  IPagingViewDemo
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import UIKit

/// Creates the Example window and installs its navigation-based scenario menu.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    /// The window attached to the current UIKit scene.
    var window: UIWindow?

    /// Connects a window scene to the root Example interface.
    ///
    /// - Parameters:
    ///   - scene: The scene being connected.
    ///   - session: The session associated with the scene.
    ///   - connectionOptions: Options supplied when UIKit created the scene.
    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        let nav = UINavigationController(rootViewController: MenuViewController())
        nav.navigationBar.prefersLargeTitles = true
        window.rootViewController = nav
        window.makeKeyAndVisible()
        self.window = window
    }
}
