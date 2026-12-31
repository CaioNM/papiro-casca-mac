// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Papiro",
    platforms: [.macOS(.v26)],
    targets: [.executableTarget(name: "Papiro", path: "Sources/Papiro")],
    swiftLanguageModes: [.v5]
)
