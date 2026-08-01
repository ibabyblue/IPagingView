# IPagingView

A nested-scrolling paging container for iOS 17+: a slide-away header, a sticky pin (tab bar), and horizontally paged lists underneath. Pure UIKit, closure-based API, zero third-party dependencies.

Inspired by [JXPagingView](https://github.com/pujiaxin33/JXPagingView) — keeping the good parts, fixing the rough ones.

![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue)
![Swift 6.2](https://img.shields.io/badge/Swift-6.2%2B-orange)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

## Features

- **Two scroll engines** — `IPagingView` (classic: header slides out, content stops at the pin) and `IPagingSmoothView` (Taobao-style: fling from the top and the list keeps scrolling, no stutter)
- **Closure-based configuration** — one `configure` closure sets header / pin / lists; no fat delegate with many required methods
- **Zero boilerplate lists** — a list only returns its view and its scroll view; scroll coordination is done internally via KVO, so lists never forward scroll callbacks
- **UIView and UIViewController lists** — pure view-backed lists keep the original lightweight initializer; view-controller-backed lists can opt into automatic UIKit child containment
- **Built-in tab bar + bring-your-own** — drop in `IPagingTabBar` for a finger-tracking segmented strip, or pass any `UIView` as the pin (implement `IPagingPinView` to get two-way sync)
- **State-preserving lazy loading** — lists are created on demand and kept alive, so each list keeps its own scroll position (no cell-reuse refresh bugs)
- **Single source of truth for selection** — `defaultSelectedIndex` is set in one place; the built-in tab bar and the pager auto-sync

## What changed vs. JXPagingView

| JXPagingView pain point | IPagingView |
|---|---|
| Fat `JXPagerViewDelegate` with many required methods | One closure-based `IPagingConfigurator` |
| Each list must call `listViewDidScrollCallback` in `scrollViewDidScroll` | Internal KVO on the list's scroll view — no forwarding code |
| `defaultSelectedIndex` set in two places | Set once; tab bar ↔ pager auto-sync |
| Cell-reuse container loses inner pull-to-refresh callbacks | Lists are kept alive; refresh works (use the Smooth engine) |
| Separate `JXPagingListRefreshView` variant for inner refresh | Smooth engine supports inner pull-to-refresh directly |

## Requirements

| | Minimum |
|---|---|
| iOS | 17.0 |
| Swift | 6.2 |
| Xcode | 26.0 |

## Installation

### Swift Package Manager

In Xcode, choose **File → Add Package Dependencies** and enter the repository URL.

To add IPagingView in `Package.swift`, declare the package dependency:

```swift
dependencies: [
    .package(url: "https://github.com/ibabyblue/IPagingView", from: "0.3.0")
]
```

Then add the IPagingView product to your target:

```swift
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "IPagingView", package: "IPagingView")
        ]
    )
]
```

## Quick Start

Make each list conform to `IPagingListViewDelegate`. A pure `UIView` list only returns itself and its inner scroll view:

```swift
final class FeedListView: UIView, IPagingListViewDelegate {
    private let tableView = UITableView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(tableView)
        // ... set up dataSource / delegate ...
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func listView() -> UIView { self }
    func listScrollView() -> UIScrollView { tableView }
}
```

Then build the pager with the lightweight initializer:

```swift
let paging = IPagingView { make in
    make.header(profileHeaderView, height: 200)
    make.pin(IPagingTabBar(titles: ["Featured", "Hot", "Latest"]), height: 44)
    make.lists([featuredView, hotView, latestView]) // [IPagingListViewDelegate]
}
view.addSubview(paging)
```

If a list is backed by `UIViewController`, return the controller's `view` and pass the hosting view controller to the pager so IPagingView can manage UIKit child containment. Do not use the lightweight initializer for controller-backed lists; debug builds report this misuse because UIKit lifecycle callbacks would otherwise be skipped.

```swift
final class FeedListViewController: UIViewController, IPagingListViewDelegate {
    private let tableView = UITableView()
    override func loadView() { view = tableView }
    // ... set up dataSource / delegate in viewDidLoad ...

    func listView() -> UIView { view }              // returning `view` loads the VC
    func listScrollView() -> UIScrollView { tableView }

    func listViewDidAppear(at index: Int) {
        // Track this list as the actually visible page.
    }
}
```

```swift
let paging = IPagingView(parentViewController: self) { make in
    make.header(profileHeaderView, height: 200)
    make.pin(IPagingTabBar(titles: ["Featured", "Hot", "Latest"]), height: 44)
    make.lists([recommendVC, hotVC, latestVC])      // [IPagingListViewDelegate]
}
view.addSubview(paging)
```

Swap `IPagingView` for `IPagingSmoothView` to get the continuous-scroll behavior — the configuration is identical.

## Documentation

- [DocC catalog](Sources/IPagingView/IPagingView.docc/IPagingView.md) — concepts, lifecycle rules, engine selection, list integration, and symbol reference
- [Example app](Example/README.md) — a runnable two-by-four integration matrix with a shared test scheme
- [Changelog](CHANGELOG.md) — release history and migration notes

### Custom pin / styled tab bar

```swift
// Styled built-in tab bar
let style = IPagingTabBarStyle(selectedColor: .systemBlue, indicatorColor: .systemBlue)
make.pin(IPagingTabBar(titles: titles, style: style), height: 44)

// Any custom view; implement IPagingPinView for two-way sync
final class MyPin: UIView, IPagingPinView {
    var onPagingSelect: ((Int) -> Void)?
    func pagingDidScroll(toProgress progress: CGFloat) { /* move indicator */ }
}
```

## API Reference

```swift
// Engines (same initializer shape)
public final class IPagingView: UIView {
    public init(configure: (IPagingConfigurator) -> Void)
    public init(parentViewController: UIViewController, configure: (IPagingConfigurator) -> Void)
    public var currentIndex: Int { get }
    public func scrollToList(at index: Int, animated: Bool)
    public func reloadData()
}
public final class IPagingSmoothView: UIView { /* same surface */ }

// Configuration
public final class IPagingConfigurator {
    public func header(_ view: UIView, height: CGFloat)
    public func pin(_ view: UIView, height: CGFloat)
    public func lists(count: @escaping () -> Int, at: @escaping (Int) -> IPagingListViewDelegate)
    public func lists(_ items: [IPagingListViewDelegate])
    public var defaultSelectedIndex: Int
}

// List protocol — no scroll-callback boilerplate
public protocol IPagingListViewDelegate: AnyObject {
    func listView() -> UIView
    func listScrollView() -> UIScrollView
    func listViewController() -> UIViewController?  // default: self as? UIViewController
    func listViewDidAppear(at index: Int)           // default: no-op
    func listViewDidDisappear(at index: Int)        // default: no-op
}

// Pin sync protocol + built-in tab bar
public protocol IPagingPinView: UIView {
    func pagingDidScroll(toProgress progress: CGFloat)
    var onPagingSelect: ((Int) -> Void)? { get set }
}
public final class IPagingTabBar: UIView, IPagingPinView {
    public init(titles: [String], style: IPagingTabBarStyle = .init())
}
```

## Edge-Case Behavior

| Case | Behavior |
|---|---|
| Empty list set | Renders header + pin only; no pages |
| `defaultSelectedIndex` out of range | Clamped to a valid index |
| Negative header / pin height | Clamped to 0 |
| Non-current (preloaded) list scrolling | Locked to top until it becomes current |
| List visibility callbacks | Only the actual current list receives `listViewDidAppear(at:)` / `listViewDidDisappear(at:)`; preloaded neighbor lists do not |
| Lists backed by `UIViewController` | Use `init(parentViewController:configure:)`; debug builds report lightweight-initializer misuse, and the container will call `addChild` / `didMove` / `removeFromParent` for loaded lists |
| Inner pull-to-refresh | Use `IPagingSmoothView`; the classic engine reveals the header instead |
| Smooth list cell heights | The Smooth engine preserves each list's existing top `contentInset` and adds its own header + pin space on top; prefer fixed/known row heights (set `estimatedRowHeight` realistically) — pure self-sizing cells can jitter with large effective top insets |

## Example

Open `Example/IPagingViewDemo.xcodeproj` and run the shared `IPagingViewDemo` scheme on a simulator. The home page switches between two implementations:

1. **UIView** — every demo row uses pure `UIView` lists and the original initializer.
2. **UIViewController** — every demo row uses view-controller-backed lists and `parentViewController`.

Both home-page modes include Classic, Smooth, Custom Pin, and Refresh scenes.

The Example also includes an app-hosted smoke test that keeps this complete scenario matrix executable. See [Example/README.md](Example/README.md) for the source guide and command-line test recipe.

## Design Notes

- **Shared core** — both engines share `IPagingListContainerView` (a horizontally paged `UIScrollView` with state-preserving lazy loading), the `IPagingListViewDelegate` protocol, the `IPagingTabBar`, and a KVO-based scroll observer.
- **View controller containment** — if a list is a `UIViewController`, or its delegate overrides `listViewController()`, pass `parentViewController` to the pager and it will manage UIKit child containment as lists are lazily loaded and reloaded. Pure `UIView` lists can keep using the original initializer; controller-backed lists should not.
- **Classic engine** — a plain-style `UITableView` whose `tableHeaderView` is the header and whose single section header is the pin (sticky for free). Its pan gesture recognizes simultaneously with the inner list's pan; each `didScroll` clamps whichever scroll view shouldn't move, converging on a jump-free invariant: *either the header is visible with the list pinned to top, or the header is hidden with the list scrolling.*
- **Smooth engine** — each list keeps its original `contentInset.top` and additionally reserves `headerHeight + pinHeight`, while a floating header container is positioned from the current list's `contentOffset`. Because the header lives inside each list's scroll, flinging from the top scrolls continuously with no stop at the pin.

## Out of Scope

- Vertical paging (horizontal pages only)
- macOS / Mac Catalyst
- A full-featured segmented control (see the sibling `ITabPager` package); the built-in tab bar covers common paging cases only
- CocoaPods (SPM only)
