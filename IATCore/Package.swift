// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "IATCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "IATCore", targets: ["IATCore"]),
    ],
    targets: [
        .target(
            name: "IATCore",
            resources: [.process("Definitions"), .copy("Templates"), .copy("Design")]
        ),
        .testTarget(
            name: "IATCoreTests",
            dependencies: ["IATCore"],
            resources: [.process("Resources")]
        ),
    ]
)
