// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "dcheck",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../../../IATCore")],
    targets: [.executableTarget(name: "dcheck", dependencies: ["IATCore"])]
)
