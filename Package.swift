// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QuietAll",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "QuietAll"
        )
    ]
)
