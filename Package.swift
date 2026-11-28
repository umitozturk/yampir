// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Yampir",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Yampir", path: "Sources/Yampir")
    ]
)
