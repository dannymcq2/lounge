// swift-tools-version: 5.9
import PackageDescription

// Linux is supported by SwiftPM whenever Sources stay portable (no Apple-only imports).
// CI should run `swift test` on macOS and Linux.
let package = Package(
    name: "LoungeCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v13),
    ],
    products: [
        .library(name: "LoungeCore", targets: ["LoungeCore"]),
    ],
    targets: [
        .target(name: "LoungeCore"),
        .testTarget(
            name: "LoungeCoreTests",
            dependencies: ["LoungeCore"]
        ),
    ]
)
