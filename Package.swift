// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PostIt",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "PostIt", path: "Sources/PostIt")
    ]
)
