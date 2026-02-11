// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "ApiService",
    platforms: [.iOS(.v15)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "ApiService",
            targets: ["ApiService"]
        ),
    ],
    dependencies: [
            .package(
                url: "https://github.com/Alamofire/Alamofire.git",
                from: "5.9.0"
            )
        ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "ApiService",
            dependencies: [
                    .product(name: "Alamofire", package: "Alamofire")
                ],
            swiftSettings: [
                    // Most pragmatic choice right now
                    .swiftLanguageMode(.v5),
                    // or (if you want to stay on Swift 6 but silence most warnings):
                    // .enableUpcomingFeature("ConciseMagicFile"),
                    // .enableExperimentalFeature("StrictConcurrency", proposed: .targeted)
                ]
        ),

    ]
)
