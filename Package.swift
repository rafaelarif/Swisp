// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Swisp",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Swisp", targets: ["Swisp"]),
        .library(name: "SwispCore", targets: ["SwispCore"]),
    ],
    targets: [
        // Pure-logic library — no AppKit dependency, fully unit-testable
        .target(
            name: "SwispCore",
            dependencies: [],
            path: "Sources/SwispCore"
        ),
        // macOS executable — AppKit UI
        .executableTarget(
            name: "Swisp",
            dependencies: ["SwispCore"],
            path: "Sources/Swisp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Cocoa"),
            ]
        ),
        // Unit tests for the core library
        .testTarget(
            name: "SwispCoreTests",
            dependencies: ["SwispCore"],
            path: "Tests/SwispCoreTests"
        ),
    ]
)
