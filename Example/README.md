# IPagingView Example

This checked-in UIKit application demonstrates the package's complete integration surface with both view-backed and controller-backed lists.

## Run the Example

1. Open `IPagingViewDemo.xcodeproj` in Xcode.
2. Select the shared `IPagingViewDemo` scheme.
3. Run on an iOS 17 or newer simulator.

The project resolves the package from the repository root through a local Swift package reference, so Example changes always build against the current source checkout.

## Scenario Matrix

Use the navigation-title segmented control to run every scenario with either ownership model:

| Scenario | What it demonstrates |
| --- | --- |
| Classic | Header-first nested scrolling with a sticky `IPagingTabBar` |
| Smooth | Continuous vertical momentum through the shared header |
| Custom Pin | A `UISegmentedControl` implementation of `IPagingPinView` |
| Refresh | Inner pull-to-refresh and incremental loading with the smooth engine |

- **UIView** uses `IPagingView(configure:)` or `IPagingSmoothView(configure:)` with standalone list views.
- **UIViewController** uses the parent-controller initializer so IPagingView manages UIKit child containment.

## Source Guide

- `MenuViewController.swift` defines the two-by-four scenario catalog.
- `DemoListView.swift` is the minimal view-backed list integration.
- `DemoListViewController.swift` demonstrates controller-backed pages and lifecycle callbacks.
- `ClassicPagingDemoVC.swift` and `SmoothPagingDemoVC.swift` compare the two engines with identical configuration.
- `CustomPinDemoVC.swift` implements a custom two-way synchronized pin.
- `RefreshListDemoVC.swift` demonstrates list-owned refresh behavior.

## Tests

The shared scheme includes `IPagingViewDemoTests`, which verifies that both ownership modes and all four scenarios remain exposed:

```sh
xcodebuild test \
  -project Example/IPagingViewDemo.xcodeproj \
  -scheme IPagingViewDemo \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  CODE_SIGNING_ALLOWED=NO
```
