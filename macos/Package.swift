// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RemMeter",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "RemMeterCore", targets: ["RemMeterCore"]),
        .executable(name: "RemMeterPreview", targets: ["RemMeterPreview"])
    ],
    targets: [
        .target(name: "RemMeterCore"),
        .executableTarget(name: "RemMeterPreview", dependencies: ["RemMeterCore"]),
        .testTarget(name: "RemMeterCoreTests", dependencies: ["RemMeterCore"])
    ]
)
