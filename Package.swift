// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ServeHub",
    platforms: [.iOS(.v17)],
    targets: [
        .executableTarget(
            name: "ServeHub",
            path: "ServeHub"
        ),
    ]
)
