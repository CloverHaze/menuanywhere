// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MenuAnywhere",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "MenuAnywhere", exclude: ["Resources"]),
        .testTarget(name: "MenuAnywhereTests", dependencies: ["MenuAnywhere"])
    ]
)
