# Changelog

All notable changes to IPagingView are documented in this file.

## 0.3.0 - 2026-07-18

- Added declaration-level DocC comments across package and Example sources.
- Added a complete DocC catalog covering setup, engine selection, list integration, custom pins, lifecycle, and reloading.
- Promoted the UIKit demo to a checked-in `Example` application with a source guide, shared scheme, and smoke-test target.
- Added repository documentation navigation and local contributor guidance.

## 0.2.0

- Corrected settled-index callbacks for nonanimated page selection.
- Coordinated `scrollsToTop` ownership across loaded lists and restored caller-owned values.
- Added stable list visibility callbacks and automatic containment for controller-backed pages.
- Expanded the UIKit demo to cover view-backed and controller-backed lists.

## 0.1.0

- Introduced classic and smooth paging engines.
- Added closure-based header, pin, list, and initial-selection configuration.
- Added lazy state-preserving list pages, a built-in tab bar, custom pin synchronization, and the initial UIKit demo.
