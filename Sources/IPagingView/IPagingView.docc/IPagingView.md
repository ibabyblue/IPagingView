# ``IPagingView``

Build horizontally paged UIKit interfaces with a collapsible header, a pinned control, and independently scrolling lists.

## Overview

IPagingView coordinates a shared header and pin with lazy, state-preserving list pages. Configure either ``IPagingView`` for classic nested scrolling or ``IPagingSmoothView`` for continuous momentum, then provide stable objects that conform to ``IPagingListViewDelegate``.

```swift
let pagingView = IPagingView(parentViewController: self) { make in
    make.header(profileHeader, height: 200)
    make.pin(IPagingTabBar(titles: ["Featured", "Hot", "Latest"]), height: 44)
    make.lists([featuredList, hotList, latestList])
    make.defaultSelectedIndex = 1
}

view.addSubview(pagingView)
```

The package observes each list's vertical scroll view internally. A list never needs to forward `UIScrollViewDelegate` callbacks to the paging container.

### Choose an engine

- Use ``IPagingView`` when the outer header should collapse first and the active list should begin scrolling after the pin reaches the top.
- Use ``IPagingSmoothView`` when a vertical fling should continue seamlessly from the header into the active list, including inner pull-to-refresh behavior.

Both engines share the same configuration and list contracts. See <doc:ChoosingPagingEngine> for behavioral differences.

### Supply stable lists

Return the same list object and the same vertical scroll view for a given index. Loaded lists are retained until `reloadData()` starts a new list generation, preserving each page's scroll position. Controller-backed lists must use the initializer that accepts a parent view controller so UIKit containment and appearance are correct.

For complete integrations, open the checked-in Example project and read <doc:IntegratingLists>.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:ChoosingPagingEngine>
- ``IPagingConfigurator``
- ``IPagingListViewDelegate``

### Paging Engines

- ``IPagingView``
- ``IPagingSmoothView``
- <doc:LifecycleAndReloading>

### Pins and Tabs

- ``IPagingPinView``
- ``IPagingTabBar``
- ``IPagingTabBarStyle``
- <doc:CustomPins>

### List Integration

- <doc:IntegratingLists>
