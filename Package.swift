// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PlateTagger",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .library(name: "PlateTagCore", targets: ["PlateTagCore"])
    ],
    targets: [
        .target(name: "PlateTagCore"),
        .testTarget(
            name: "PlateTaggerTests",
            dependencies: ["PlateTagCore"]
        )
    ]
)
