//
//  IPagingListViewDelegate.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

#if canImport(UIKit)
import UIKit

/// Describes one vertically scrollable page hosted by a paging container.
///
/// A page may be a custom `UIView`, a `UIViewController`, or another object that
/// owns a view and a vertical `UIScrollView`. The container observes the scroll
/// view internally, so conformers do not forward `scrollViewDidScroll` callbacks.
@MainActor
public protocol IPagingListViewDelegate: AnyObject {

    /// Returns the view installed in the horizontal page container.
    ///
    /// - Returns: The page's stable root view.
    func listView() -> UIView

    /// Returns the vertical scroll view coordinated with the paging engine.
    ///
    /// - Returns: A stable `UIScrollView`, `UITableView`, or `UICollectionView` instance.
    func listScrollView() -> UIScrollView

    /// Returns the view controller that owns the list, when applicable.
    ///
    /// Controller-backed lists must use a paging initializer that accepts a parent
    /// view controller so UIKit child containment can be managed correctly.
    ///
    /// - Returns: The owning view controller, or `nil` for a view-backed list.
    func listViewController() -> UIViewController?

    /// Notifies the list that it became the settled, visible page.
    ///
    /// - Parameter index: The list's current page index.
    func listViewDidAppear(at index: Int)

    /// Notifies the list that it stopped being the settled, visible page.
    ///
    /// - Parameter index: The list's previous page index.
    func listViewDidDisappear(at index: Int)
}

/// Default behavior for optional list ownership and visibility hooks.
public extension IPagingListViewDelegate {

    /// Returns `self` when the conformer is a `UIViewController`.
    ///
    /// - Returns: The conforming controller, or `nil` for non-controller lists.
    func listViewController() -> UIViewController? {
        self as? UIViewController
    }

    /// Performs no work when a conformer does not need an appearance callback.
    ///
    /// - Parameter index: The list's current page index.
    func listViewDidAppear(at index: Int) {}

    /// Performs no work when a conformer does not need a disappearance callback.
    ///
    /// - Parameter index: The list's previous page index.
    func listViewDidDisappear(at index: Int) {}
}
#endif
