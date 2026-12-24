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
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing.git", from: "1.19.0")
    ],
    targets: [
        .target(
            name: "DataSourceController",
            path: "DataSourceController"
        ),
        .testTarget(
            name: "DataSourceControllerTests",
            dependencies: [
                "DataSourceController",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing")
            ],
            path: "DataSourceControllerTests",
            exclude: ["Tests/__Snapshots__"]
        )
    ]
)
