// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SentriKitMonitor",
    platforms: [.iOS(.v13), .macOS(.v10_15)],
    products: [
        .library(name: "SentriKitMonitor", targets: ["SentriKitMonitor"])
    ],
    targets: [
        .target(name: "SentriKitMonitor", path: "SentriKit"),
        .testTarget(name: "SentriKitTests", dependencies: ["SentriKitMonitor"], path: "SentriKitTests")
    ]
)
