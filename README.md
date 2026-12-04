# SimpleHUD

A simple HUD for UIKit.
<br>
<img src="ReadmeResource/activityIndicator.gif" width="150">
<img src="ReadmeResource/circleStroke.gif" width="150">
<img src="ReadmeResource/circleRotateChase.gif" width="150">
<img src="ReadmeResource/circleSpinFade.gif" width="150">
<img src="ReadmeResource/threeDots.gif" width="150">
<img src="ReadmeResource/fiveBars.gif" width="150">
<img src="ReadmeResource/progress.gif" width="150">
<img src="ReadmeResource/icon.gif" width="150">
<br>

## 📋 Requirements

- iOS 15.0+
- Xcode 16.0+ (Swift 6 toolchain)
- UIKit. Apps can use the Swift 5 or Swift 6 language mode.

## 📲 Installation

SimpleHUD is distributed with Swift Package Manager.

### Xcode

- File > Add Package Dependencies…
- Add `https://github.com/knottx/SimpleHUD.git`
- Select "Up to Next Major Version" from "2.0.0" and add the `SimpleHUD` library to your app target

### Package.swift

```swift
dependencies: [
    .package(url: "https://github.com/knottx/SimpleHUD.git", from: "2.0.0"),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [
            .product(name: "SimpleHUD", package: "SimpleHUD"),
        ]
    ),
]
```

## 📝 How

### Code Implementation

`SimpleHUD` is a UIKit view that runs on the main actor. Create, show and dismiss it on the main thread, for example from a view controller.

```swift
import SimpleHUD
```

```swift
var simpleHUD: SimpleHUD = SimpleHUD()
```

Show HUD. The HUD covers the view you pass, centers its content in that view and follows it when it resizes. Showing it again replaces the visible HUD.

```swift
self.simpleHUD.show(at: self.view)
```

Dismiss HUD

```swift
self.simpleHUD.dismiss()
```

### Change Simple HUD Type and Color

```swift
self.simpleHUD.show(at: self.view, type: .circleStroke, tintColor: .systemBlue)
```

Every parameter after `at:` is optional:

```swift
self.simpleHUD.show(at: self.view,
                    type: .threeDots,
                    tintColor: .white,
                    withBezels: true,
                    bezelsSize: CGSize(width: 100, height: 100),
                    bezelsBlurEffect: .dark)
```

The defaults are `.activityIndicator`, `.gray`, a bezel, an 80 × 80 bezel size and the `.prominent` blur.

SimpleHUDType

```text
.activityIndicator
.circleStroke
.circleRotateChase
.circleSpinFade
.threeDots
.fiveBars
.progress(value: CGFloat)
.icon(_ image: UIImage?)
```

### Progress

Call `show(at:type:)` again for every progress update. While the progress HUD is visible in the same view with the same color and bezel, its ring and percentage label update together. Values are clamped to `0...1`, and NaN shows 0%.

```swift
self.simpleHUD.show(at: self.view, type: .progress(value: 0.42))
```

### Icon

```swift
self.simpleHUD.show(at: self.view, type: .icon(UIImage(systemName: "checkmark")))
```

### Calling from background work

`show` and `dismiss` take effect immediately and must run on the main actor. From a completion handler on another queue, hop to the main actor first:

```swift
Task { @MainActor in
    self.simpleHUD.dismiss()
}
```

## 🔄 Migrating from 1.x

- **CocoaPods is no longer supported.** 1.7.2 is the last CocoaPods release. Remove `pod 'SimpleHUD'` from your Podfile, run `pod install`, then add the package as described in [Installation](#-installation).
- **iOS 15.0 and Xcode 16** are now the minimums (1.x supported iOS 10).
- **`SimpleToast` is removed.** SimpleHUD is now only the HUD. Stay on 1.7.2 if you need the toast.
- **No more stacking.** In 1.x, two `show(at:)` calls needed two `dismiss()` calls. Now each `show(at:)` replaces the visible HUD and one `dismiss()` hides it. If several tasks share one HUD, call `dismiss()` when the last one finishes.
- **`dismissAll()` is removed.** Use `dismiss()`.
- **Main actor.** `SimpleHUD` is explicitly `@MainActor`, in Swift 5 and Swift 6 language mode. A synchronous function that is not isolated to the main actor can no longer call it: this is now a compile error in both language modes, where 1.x reported at most a warning. Calls inside closures that run on other queues produce warnings. Mark such callers `@MainActor`, or hop to the main actor as shown in [Calling from background work](#calling-from-background-work). View controller methods are already main-actor isolated and need no changes. In 1.x, `dismiss()` deferred its work to the main queue, so it could be called from any thread. It now runs immediately and must be called on the main thread.
- **Immediate dismissal.** `dismiss()` no longer waits for the next main-queue turn, so a HUD shown right after it stays visible.
- **Layout.** The HUD covers the view passed to `show(at:)` and centers its content in it. In 1.x it used the screen size and the view's position in its superview, which misplaced it in views that were not full screen. In a scroll view it stays over the visible area.
- **Progress.** Repeated `.progress` updates keep the HUD visible and update it in place. Values outside `0...1` are clamped, and NaN or infinite values no longer crash.
- `SimpleHUDType` is now `Sendable`. The 1.x README still showed the `color:` label, which 1.6.0 renamed to `tintColor:`.

See [CHANGELOG.md](CHANGELOG.md) for the full release history.

## 📱 Example

`Example/SimpleHUDExample.xcodeproj` is a UIKit demo app that uses this package from the local checkout. Open it and run the `SimpleHUDExample` scheme.

## 🧪 Tests

The library is UIKit-only, so run the tests on an iOS Simulator. `swift test` on macOS builds an empty module.

```sh
xcodebuild test -scheme SimpleHUD -destination 'platform=iOS Simulator,name=iPhone 17'
```
