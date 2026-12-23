// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BlockPuzzleCore",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(name: "BlockPuzzleCore", targets: ["BlockPuzzleCore"])
    ],
    targets: [
        .target(name: "BlockPuzzleCore"),
        .testTarget(
            name: "BlockPuzzleCoreTests",
            dependencies: ["BlockPuzzleCore"]
        )
    ]
)
