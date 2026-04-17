// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FilePortal",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "FilePortalKit",
            targets: ["FilePortalKit"]
        ),
        .library(
            name: "FilePortalUI",
            targets: ["FilePortalUI"]
        ),
    ],
    targets: [
        .target(
            name: "FilePortalKit"
        ),
        .target(
            name: "FilePortalUI",
            dependencies: ["FilePortalKit"]
        ),
        .executableTarget(
            name: "FilePortal",
            dependencies: ["FilePortalKit", "FilePortalUI"]
        ),
        .executableTarget(
            name: "FilePortalChecks",
            dependencies: ["FilePortalKit", "FilePortalUI"]
        ),
    ]
)
