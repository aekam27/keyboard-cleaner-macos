// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KeyboardCleaner",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "KeyboardCleaner", targets: ["KeyboardCleaner"])
    ],
    targets: [
        .executableTarget(
            name: "KeyboardCleaner",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices")
            ]
        ),
        .testTarget(name: "KeyboardCleanerTests", dependencies: ["KeyboardCleaner"])
    ],
    swiftLanguageModes: [.v5]
)
