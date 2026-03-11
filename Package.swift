// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ChePixelMCP",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "ChePixelMCPCore", targets: ["ChePixelMCPCore"])
    ],
    dependencies: [
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "0.10.2")
    ],
    targets: [
        .target(
            name: "ChePixelMCPCore",
            dependencies: [.product(name: "MCP", package: "swift-sdk")],
            path: "Sources/ChePixelMCPCore"
        ),
        .executableTarget(
            name: "ChePixelMCP",
            dependencies: ["ChePixelMCPCore"],
            path: "Sources/ChePixelMCP"
        ),
        .testTarget(
            name: "ChePixelMCPTests",
            dependencies: ["ChePixelMCPCore"],
            path: "Tests/ChePixelMCPTests"
        )
    ]
)
