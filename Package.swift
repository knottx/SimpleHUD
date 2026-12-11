// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SimpleHUD",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "SimpleHUD",
            targets: ["SimpleHUD"]
        ),
    ],
    targets: [
        .target(
            name: "SimpleHUD"
        ),
        .testTarget(
            name: "SimpleHUDTests",
            dependencies: ["SimpleHUD"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
