# Getting Started

Create list pages, configure a paging engine, and install it in a UIKit hierarchy.

## Create a view-backed list

A list supplies a stable root view and the vertical scroll view coordinated by the engine:

```swift
import IPagingView
import UIKit

final class FeedListView: UIView, IPagingListViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .plain)

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(tableView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        tableView.frame = bounds
    }

    func listView() -> UIView { self }
    func listScrollView() -> UIScrollView { tableView }
}
```

The paging engine observes `tableView` directly. Keep your existing data source, delegate, refresh control, and cell configuration inside the list.

## Configure the container

Create the page objects once and register them in display order:

```swift
let lists: [IPagingListViewDelegate] = [
    FeedListView(),
    FeedListView(),
    FeedListView(),
]

let pagingView = IPagingView { make in
    make.header(profileHeader, height: 200)
    make.pin(IPagingTabBar(titles: ["Featured", "Hot", "Latest"]), height: 44)
    make.lists(lists)
}

view.addSubview(pagingView)
```

Set the paging view's frame or constraints like any other `UIView`. The engine sizes each list page to its own bounds.

## Use controller-backed lists

When a list is a `UIViewController`, initialize the paging engine with its parent:

```swift
let pagingView = IPagingSmoothView(parentViewController: self) { make in
    make.header(profileHeader, height: 200)
    make.pin(tabBar, height: 44)
    make.lists(listViewControllers)
}
```

The engine calls `addChild(_:)`, installs the list view, and completes containment when the page loads. It removes contained children during ``IPagingView/reloadData()`` or ``IPagingSmoothView/reloadData()``. Do not use the lightweight initializer for controller-backed pages.

## Select and reload

Set ``IPagingConfigurator/defaultSelectedIndex`` before setup, or select later with `scrollToList(at:animated:)`:

```swift
pagingView.scrollToList(at: 2, animated: true)
```

The engine clamps out-of-range indices and ignores selection when the data source is empty. Call `reloadData()` only after the count or list identity changes. See <doc:LifecycleAndReloading> for reload ownership and state restoration.

## Next steps

- Compare the engines in <doc:ChoosingPagingEngine>.
- Review view and controller contracts in <doc:IntegratingLists>.
- Connect a custom segmented control in <doc:CustomPins>.
