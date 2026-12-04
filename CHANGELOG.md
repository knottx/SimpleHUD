# Changelog

All notable changes to SimpleHUD are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-12-04

SimpleHUD 2.0 contains only the HUD, is distributed with Swift Package Manager only, and requires iOS 15. See [Migrating from 1.x](README.md#-migrating-from-1x).

### Removed

- CocoaPods support. 1.7.2 is the last version published to CocoaPods.
- `SimpleToast`. Stay on 1.7.2 if you need it.
- `dismissAll()`. Use `dismiss()`.
- HUD stacking. Each `show(at:)` now replaces the visible HUD, and one `dismiss()` hides it.
- The `SimpleHUD.xcodeproj` framework project. Open `Package.swift` in Xcode to work on the package.

### Changed

- Requires iOS 15 and Xcode 16. The package uses Swift 6 tools and the Swift 6 language mode. Apps can use the Swift 5 or Swift 6 language mode.
- `SimpleHUD` is `@MainActor`. Calling it from a synchronous function that is not on the main actor is now a compile error in both language modes.
- `dismiss()` removes the HUD immediately and must be called on the main thread. Since 1.5.0 it had deferred its work to the next main-queue turn.
- The HUD covers the view passed to `show(at:)`, centers its content in that view, and follows it when it resizes. In a scroll view it stays over the visible area.
- Repeated `.progress` calls update the visible ring and label in place.
- `SimpleHUDType` is `Sendable`.

### Fixed

- `.progress` and `.icon` HUDs, and a HUD shown right after `dismissAll()`, disappeared on the next main-queue turn.
- Progress updates made in the same main-queue turn left old rings and labels in the HUD.
- NaN or infinite progress values crashed. Values outside `0...1` are now clamped instead of showing percentages such as 150%.
- The HUD was sized to the screen and placed its content using the container's position in its superview, so it was misplaced in containers that were not full screen.

### Added

- An example app in `Example/` that uses the package from the local checkout.

## [1.7.2] - 2022-07-23

### Added

- `bezelsSize` and `bezelsBlurEffect` parameters on `show(at:)`.

### Changed

- Bezels use continuous corners on iOS 13 and later.

## [1.7.1] - 2022-06-24

### Changed

- The Swift package declares iOS 10 as its minimum platform.

## [1.7.0] - 2022-06-24

### Added

- Swift Package Manager support.

### Changed

- Source files moved to `Sources/SimpleHUD`.

## [1.6.1] - 2021-08-13

### Changed

- `dismiss()` removes the indicator view without first removing its layers and animations one by one.

## [1.6.0] - 2021-07-22

### Added

- `SimpleToast`, a toast with a message, an image, or both, that dismisses itself after 0.75 seconds or when tapped.

### Changed

- Renamed `show(at:)` parameters: `color:` to `tintColor:` and `withBackground:` to `withBezels:`.
- The `.fiveBars` indicator is 24 pt tall instead of 32 pt.

## [1.5.1] - 2021-07-14

### Changed

- Internal cleanup in `dismiss()`, with no change in behavior.

## [1.5.0] - 2021-07-14

### Changed

- `dismiss()` defers its work to the main queue, so it can be called from any thread.

## [1.4.0] - 2021-05-20

### Added

- Animated previews of each HUD style in the README. The library itself is unchanged.

## [1.3.0] - 2021-04-16

### Added

- `withBackground` parameter on `show(at:)` to show the HUD without a bezel.

## [1.2.0] - 2021-04-14

### Added

- `dismissAll()` to remove a stacked HUD in one call.

## [1.1.0] - 2021-04-14

### Added

- HUD stacking: each loading `show(at:)` needs a matching `dismiss()`. `.progress` and `.icon` replace a stacked HUD.

### Changed

- Renamed `SimpleHUDType.default` to `.activityIndicator`.
- A progress value lower than the previous one animates the ring from 0.

## [1.0.0] - 2021-04-13

### Added

- `SimpleHUD` with `show(at:type:color:)` and `dismiss()`, and the `.default`, `.circleStroke`, `.circleRotateChase`, `.circleSpinFade`, `.threeDots`, `.fiveBars`, `.progress(value:)` and `.icon(_:)` styles.
- Distribution through CocoaPods, for iOS 10 and later.

[2.0.0]: https://github.com/knottx/SimpleHUD/compare/1.7.2...2.0.0
[1.7.2]: https://github.com/knottx/SimpleHUD/compare/1.7.1...1.7.2
[1.7.1]: https://github.com/knottx/SimpleHUD/compare/1.7.0...1.7.1
[1.7.0]: https://github.com/knottx/SimpleHUD/compare/1.6.1...1.7.0
[1.6.1]: https://github.com/knottx/SimpleHUD/compare/1.6.0...1.6.1
[1.6.0]: https://github.com/knottx/SimpleHUD/compare/1.5.1...1.6.0
[1.5.1]: https://github.com/knottx/SimpleHUD/compare/1.5.0...1.5.1
[1.5.0]: https://github.com/knottx/SimpleHUD/compare/1.4.0...1.5.0
[1.4.0]: https://github.com/knottx/SimpleHUD/compare/1.3.0...1.4.0
[1.3.0]: https://github.com/knottx/SimpleHUD/compare/1.2.0...1.3.0
[1.2.0]: https://github.com/knottx/SimpleHUD/compare/1.1.0...1.2.0
[1.1.0]: https://github.com/knottx/SimpleHUD/compare/1.0.0...1.1.0
[1.0.0]: https://github.com/knottx/SimpleHUD/tree/1.0.0
