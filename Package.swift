// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WindowSwitch",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "WindowSwitch", path: "Sources/WindowSwitch")
    ]
)
