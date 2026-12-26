// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ChePixelMCP",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ChePixelMCPCore", targets: ["ChePixelMCPCore"])
    ],
    dependencies: [
        .package(url: "https://github.com/PsychQuant/che-mcp-kit-swift.git", .upToNextMinor(from: "0.3.0"))
    ],
    targets: [
        .target(
            name: "ChePixelMCPCore",
            dependencies: [.product(name: "CheMCPKit", package: "che-mcp-kit-swift")],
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
