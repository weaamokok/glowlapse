// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "frame_video",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "frame-video", targets: ["frame_video"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "frame_video",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
