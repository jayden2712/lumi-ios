// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LumiCore",
    products: [
        .library(name: "LumiCore", targets: ["LumiCore"])
    ],
    targets: [
        .target(name: "LumiCore"),
        .testTarget(name: "LumiCoreTests", dependencies: ["LumiCore"]),
    ],
    swiftLanguageModes: [.v6]
)
