// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SizeUp",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "SizeUp",
            targets: ["SizeUp"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "SizeUp",
            dependencies: [],
            path: "Sources/SizeUp"
        ),
        .testTarget(
            name: "SizeUpTests",
            dependencies: ["SizeUp"],
            path: "Tests/SizeUpTests"
        )
    ]
)
