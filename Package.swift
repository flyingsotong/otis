// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Otis",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Otis", targets: ["Otis"])
    ],
    targets: [
        .executableTarget(
            name: "Otis",
            path: "Sources/Otis",
            linkerSettings: [
                .linkedFramework("Security"),
                .linkedFramework("AppKit")
            ]
        )
    ]
)
