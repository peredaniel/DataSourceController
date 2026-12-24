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
            path: "DataSourceController",
            exclude: ["Info.plist", "DataSourceController.h"]
        ),
        .testTarget(
            name: "DataSourceControllerTests",
            dependencies: [
                "DataSourceController",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing")
            ],
            path: "DataSourceControllerTests",
            exclude: ["Info.plist", "Tests/__Snapshots__"],
            resources: [.copy("Data/DataModels.json")]
        )
    ],
    // The 1.x code predates strict concurrency; the 2.0 rewrite switches to the Swift 6 language mode.
    swiftLanguageModes: [.v5]
)
