// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "RealtimeAPIKit",
    platforms: [.iOS(.v27), .watchOS(.v27), .macOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "RealtimeAPIKit", targets: ["RealtimeAPIKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-openapi-runtime", from: "1.13.4"),
        .package(url: "https://github.com/apple/swift-openapi-urlsession", from: "1.4.0"),
        .package(url: "https://github.com/apple/swift-http-types", from: "1.8.0"),
    ],
    targets: [
        .target(
            name: "RealtimeAPIKit",
            dependencies: [
                .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime"),
                .product(name: "OpenAPIURLSession", package: "swift-openapi-urlsession"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ]),
        .testTarget(
            name: "RealtimeAPIKitTests",
            dependencies: [
                "RealtimeAPIKit",
                .product(name: "OpenAPIRuntime", package: "swift-openapi-runtime"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ]),
    ]
)
