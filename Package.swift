// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OpenTodo",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "OpenTodo", targets: ["OpenTodo"])
    ],
    targets: [
        .executableTarget(
            name: "OpenTodo",
            path: "Sources/OpenTodo",
            linkerSettings: [
                .linkedFramework("Security"),
                .linkedFramework("AppKit")
            ]
        )
    ]
)
