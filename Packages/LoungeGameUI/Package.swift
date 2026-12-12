// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LoungeGameUI",
    platforms: [
        .iOS(.v17),
        .macOS(.v13),
    ],
    products: [
        .library(name: "LoungeGameUI", targets: ["LoungeGameUI"]),
    ],
    dependencies: [
        .package(path: "../LoungeCore"),
    ],
    targets: [
        .target(
            name: "LoungeGameUI",
            dependencies: ["LoungeCore"]
        ),
    ]
)
