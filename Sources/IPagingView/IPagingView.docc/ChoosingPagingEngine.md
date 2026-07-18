# Choosing a Paging Engine

Choose between classic nested scrolling and continuous smooth scrolling without changing the configuration surface.

## Compare behavior

| Behavior | ``IPagingView`` | ``IPagingSmoothView`` |
| --- | --- | --- |
| Vertical ownership | Outer table collapses the header, then the current list scrolls | Current list owns the full vertical gesture |
| Momentum across the pin | Stops at the handoff boundary | Continues through the header-to-list transition |
| Header implementation | Table header with a sticky section pin | Floating overlay driven by list offsets |
| Inner pull-to-refresh | Pulling down reveals the shared header | Supported on the active list |
| Existing list inset | Read through adjusted inset during coordination | Captured, extended by header plus pin, then restored |

## Use classic nested scrolling

Create ``IPagingView`` when the interface should have a distinct handoff: the shared header moves away first, the pin sticks, and then the active list scrolls. This model is a good fit for profile and category pages where exposing the header again is the expected downward-pull behavior.

The classic engine clamps the inactive side of the handoff. While the header is visible, the current list remains at its resting top. After the pin reaches the top, the outer table remains fixed and the list can scroll.

## Use continuous smooth scrolling

Create ``IPagingSmoothView`` when users should be able to fling from the shared header deep into the current list in one gesture. The engine reserves header and pin space in each loaded list's top inset and derives the floating header position from that list's content offset.

The smooth engine captures each list's original top inset, indicator inset, inset-adjustment behavior, and `scrollsToTop` value. It restores those values when lists are reloaded or the paging view is released.

## Switch engines safely

Both engines accept ``IPagingConfigurator`` and the same ``IPagingListViewDelegate`` objects:

```swift
let pagingView = IPagingSmoothView(parentViewController: self) { make in
    make.header(headerView, height: headerHeight)
    make.pin(tabBar, height: pinHeight)
    make.lists(lists)
}
```

When switching to the smooth engine, verify that self-sizing list content remains stable with the larger effective top inset and that refresh controls are owned by the list scroll views. When switching to the classic engine, verify that pulling below the list's top should reveal the shared header rather than trigger an inner refresh.
