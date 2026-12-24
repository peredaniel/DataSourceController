// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "DataSourceController",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "DataSourceController", targets: ["DataSourceController"])
    ],
    targets: [
        .target(
            name: "DataSourceController",
            path: "DataSourceController"
        ),
        .testTarget(
            name: "DataSourceControllerTests",
            dependencies: ["DataSourceController"],
            path: "DataSourceControllerTests"
        )
    ]
)
