// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "GeneralApiServices",
    platforms: [.iOS(.v15)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "GeneralApiServices",
            targets: ["GeneralApiServices"]),
        .library(
              name: "MoreComplicatedService",
              targets: ["MoreComplicatedService"]
          ),
        .library(
              name: "ImageLoaderHelper",
              targets: ["ImageLoaderHelper"]
          ),
        
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(name: "GeneralApiServices"),
        .target(name: "MoreComplicatedService"),
        .target(name: "ImageLoaderHelper")
    ]
)
