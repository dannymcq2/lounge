// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LoungeClient",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "LoungeClient", targets: ["LoungeClient"]),
    ],
    dependencies: [
        .package(path: "../LoungeCore"),
    ],
    targets: [
        .target(
            name: "LoungeClient",
            dependencies: ["LoungeCore"]
        ),
        .testTarget(
            name: "LoungeClientTests",
            dependencies: ["LoungeClient"]
        ),
    ]
)
