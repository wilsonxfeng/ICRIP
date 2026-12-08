// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ICRIP",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "ICRIP", targets: ["ICRIP"])],
    targets: [
        .target(name: "ICRIPCore"),
        .executableTarget(name: "ICRIP", dependencies: ["ICRIPCore"]),
        .testTarget(name: "ICRIPCoreTests", dependencies: ["ICRIPCore", "ICRIP"])
    ]
)
