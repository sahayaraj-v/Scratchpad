// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TinyTextEditor",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "TinyTextEditor",
            targets: ["TinyTextEditor"]
        )
    ],
    targets: [
        .executableTarget(
            name: "TinyTextEditor",
            path: "Sources/TinyTextEditor"
        )
    ]
)
