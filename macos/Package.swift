// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RemMeter",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "RemMeterCore", targets: ["RemMeterCore"])
    ],
    targets: [
        .target(name: "RemMeterCore"),
        .testTarget(name: "RemMeterCoreTests", dependencies: ["RemMeterCore"])
    ]
)
