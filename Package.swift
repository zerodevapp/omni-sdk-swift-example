// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GasSponsorshipDemo",
    platforms: [.iOS(.v17), .macOS(.v14)],
    dependencies: [
        // ZeroDev Omni SDK — pre-built xcframework, no Zig needed
        .package(url: "https://github.com/zerodevapp/zerodev-omni-sdk.git", from: "0.0.1-alpha.2"),
        // Privy iOS SDK for auth + embedded wallets
        .package(url: "https://github.com/privy-io/privy-ios.git", from: "2.10.0"),
    ],
    targets: [
        .executableTarget(
            name: "GasSponsorshipDemo",
            dependencies: [
                .product(name: "ZeroDevAA", package: "zerodev-omni-sdk"),
                .product(name: "Privy", package: "privy-ios"),
            ],
            path: "Sources"
        ),
    ]
)
