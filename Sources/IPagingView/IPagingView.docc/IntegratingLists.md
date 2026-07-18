# Integrating Lists

Provide stable list identity, correct controller containment, and optional visibility callbacks.

## Adopt the list contract

Every page conforms to ``IPagingListViewDelegate`` and returns:

- A stable root view from ``IPagingListViewDelegate/listView()``.
- A stable vertical scroll view from ``IPagingListViewDelegate/listScrollView()``.
- An owning controller from ``IPagingListViewDelegate/listViewController()`` when the page is controller-backed.

`UITableView` and `UICollectionView` already satisfy the vertical scroll-view requirement. The returned scroll view must be the one whose content offset represents vertical progress for the page.

## Preserve identity

The lazy form of ``IPagingConfigurator/lists(count:at:)`` requests pages by index:

```swift
let lists = [newsList, videosList, favoritesList]

make.lists(
    count: { lists.count },
    at: { index in lists[index] }
)
```

Return the same object whenever the same index is requested within a list generation. Creating a new object on every call can break containment, scroll observation, and page state. The array form, ``IPagingConfigurator/lists(_:)``, retains stable objects for you.

## Integrate a view controller

A controller can conform directly:

```swift
final class FeedViewController: UIViewController, IPagingListViewDelegate {
    private let tableView = UITableView()

    override func loadView() {
        view = tableView
    }

    func listView() -> UIView { view }
    func listScrollView() -> UIScrollView { tableView }

    func listViewDidAppear(at index: Int) {
        // Resume work that belongs only to the settled page.
    }

    func listViewDidDisappear(at index: Int) {
        // Pause page-specific work.
    }
}
```

Pass the owner of the paging view to `init(parentViewController:configure:)`. The default implementation of ``IPagingListViewDelegate/listViewController()`` returns the conforming object when it is a `UIViewController`.

## Observe settled visibility

The appearance methods describe settled paging selection, not UIKit view attachment. Neighboring pages may be loaded in advance, but they do not receive `listViewDidAppear(at:)` until selection settles. Use these hooks for analytics, media playback, and other current-page work.

## Handle status-bar scrolling

The engines ensure only the current loaded list participates in status-bar scroll-to-top behavior. Caller-owned `scrollsToTop` values are restored when a list generation ends. Avoid changing `scrollsToTop` concurrently while the paging engine owns the list.

## Update the collection

After inserting, deleting, reordering, or replacing list objects, update the data source and call `reloadData()`. The engine detaches loaded controllers, invalidates observations, restores modified scroll-view state, and constructs a new lazy generation.
