// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ImagePullProbe",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "ImagePullProbe")
    ]
)
