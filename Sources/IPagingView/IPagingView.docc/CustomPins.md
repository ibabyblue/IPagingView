# Building a Custom Pin

Synchronize any pinned UIKit control with horizontal paging progress and user selection.

## Use the built-in tab bar

``IPagingTabBar`` provides equal paging behavior with configurable typography, colors, spacing, and indicator geometry:

```swift
let style = IPagingTabBarStyle(
    selectedFont: .boldSystemFont(ofSize: 16),
    unselectedFont: .systemFont(ofSize: 16),
    selectedColor: .systemBlue,
    unselectedColor: .secondaryLabel,
    indicatorColor: .systemBlue
)

let tabBar = IPagingTabBar(
    titles: ["Featured", "Hot", "Latest"],
    style: style
)
```

Keep the number of titles equal to the configured list count. Debug builds report a mismatch.

## Adopt the synchronization protocol

Any `UIView` can conform to ``IPagingPinView``:

```swift
final class SegmentedPinView: UIView, IPagingPinView {
    var onPagingSelect: ((Int) -> Void)?

    func pagingDidScroll(toProgress progress: CGFloat) {
        // Interpolate the indicator between floor(progress) and ceil(progress).
    }

    @objc private func selectionChanged(_ sender: UISegmentedControl) {
        onPagingSelect?(sender.selectedSegmentIndex)
    }
}
```

The paging engine writes fractional progress through ``IPagingPinView/pagingDidScroll(toProgress:)`` during interactive horizontal movement and writes the settled index after selection. The custom pin invokes ``IPagingPinView/onPagingSelect`` when the user chooses a page.

## Use a visual-only pin

Pass any `UIView` to ``IPagingConfigurator/pin(_:height:)`` when two-way selection is unnecessary. The engine still positions and pins the view, but it does not send progress or receive selection events.

## Keep ownership one-directional

Treat the paging engine as the source of truth for current progress. A pin should render the value it receives and call `onPagingSelect` only for a direct user choice. Do not call the selection closure again from `pagingDidScroll(toProgress:)`, because that creates a feedback loop.
