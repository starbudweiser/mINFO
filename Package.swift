// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "mINFO",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "mINFOCore", targets: ["mINFOCore"]),
        .executable(name: "mINFO", targets: ["mINFO"])
    ],
    targets: [
        .target(
            name: "mINFOCore",
            path: "Sources/mINFOCore"
        ),
        .executableTarget(
            name: "mINFO",
            dependencies: ["mINFOCore"],
            path: "Sources/mINFO"
        ),
        .testTarget(
            name: "mINFOTests",
            dependencies: ["mINFOCore"],
            path: "Tests/mINFOTests"
        )
    ]
)
