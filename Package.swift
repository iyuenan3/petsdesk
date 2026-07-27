// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "petsdesk",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(name: "PetsDeskCore", targets: ["PetsDeskCore"]),
        .executable(name: "petsdesk", targets: ["PetsDeskApp"]),
    ],
    targets: [
        .target(
            name: "PetsDeskCore",
            path: "src/PetsDeskCore"
        ),
        .executableTarget(
            name: "PetsDeskApp",
            dependencies: ["PetsDeskCore"],
            path: "src/PetsDeskApp"
        ),
        .testTarget(
            name: "PetsDeskCoreTests",
            dependencies: ["PetsDeskCore"],
            path: "Tests/PetsDeskCoreTests"
        ),
    ]
)
