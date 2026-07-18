# Managing Lifecycle and Reloading

Understand lazy loading, settled visibility, scroll-state ownership, and list-generation replacement.

## Load pages lazily

The paging container asks for a list only when that page or a neighboring page is needed. Once loaded, a list remains alive for the current generation so its content offset and view state survive horizontal navigation.

``IPagingView/currentIndex`` and ``IPagingSmoothView/currentIndex`` report the settled page. During an interactive transition, continue to treat the previously settled page as current until the container completes selection.

## Respond to visibility

Implement ``IPagingListViewDelegate/listViewDidAppear(at:)`` and ``IPagingListViewDelegate/listViewDidDisappear(at:)`` for work that belongs to the selected page. These callbacks are independent of UIKit controller appearance callbacks: lazy neighboring pages may already be attached, while only one list is the settled page.

## Reload after identity changes

Call `reloadData()` after the list count, order, or object identity changes:

```swift
models = updatedModels
lists = models.map(FeedListViewController.init)
pagingView.reloadData()
```

A reload:

1. Ends the current list generation.
2. Invalidates vertical scroll observation.
3. Restores caller-owned scroll settings changed by the engine.
4. Removes loaded controller-backed lists from their parent.
5. Requests pages again from the updated data source.

Header, pin, and configurator closures remain the same. If those structural values must change, construct a new paging view.

## Understand index clamping

The configured ``IPagingConfigurator/defaultSelectedIndex`` and calls to `scrollToList(at:animated:)` are clamped into the valid list range. An empty data source accepts neither initial nor programmatic selection. After a reload reduces the count, the engine settles on a valid surviving index.

## Preserve caller-owned scroll state

Both engines temporarily coordinate `scrollsToTop`. The smooth engine additionally changes top content inset, vertical indicator inset, and automatic inset adjustment. It captures the original values once per scroll-view identity and restores them at reload or deinitialization.

Return stable scroll-view objects and avoid replacing a list's scroll view without reloading the paging data. That keeps observation and restoration paired with the correct object.
