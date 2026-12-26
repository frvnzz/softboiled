// swift-tools-version:5.9
import PackageDescription

// Used for tests and editors. scripts/build.sh builds the actual app.
let package = Package(
    name: "Softboiled",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SoftboiledCore"),
        .executableTarget(name: "Softboiled", dependencies: ["SoftboiledCore"]),
        .testTarget(name: "SoftboiledCoreTests", dependencies: ["SoftboiledCore"]),
    ]
)
