// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "justwisper",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/argmax-oss-swift.git", exact: "0.18.0")
    ],
    targets: [
        .executableTarget(
            name: "justwisper",
            dependencies: [
                .product(name: "WhisperKit", package: "argmax-oss-swift")
            ],
            path: "Sources/justwisper"
        ),
        .testTarget(
            name: "justwisperTests",
            dependencies: ["justwisper"],
            path: "Tests/justwisperTests"
        )
    ]
)
