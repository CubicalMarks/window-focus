// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "window-focus",
    platforms: [.macOS(.v26)],
    products: [.executable(name: "window-focus", targets: ["WindowFocus"])],
    targets: [
        .executableTarget(name: "WindowFocus"),
        .testTarget(name: "WindowFocusTests", dependencies: ["WindowFocus"]),
    ]
)
