//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import SnapshotTesting
import Testing

@MainActor
@Suite("UICollectionView data source", SnapshotReference.trait)
struct UICollectionViewDataSourceTests {
    @Test("Renders the expected collection", arguments: SnapshotScenario.allCases)
    func rendering(scenario: SnapshotScenario) {
        let viewController = MockCollectionViewController()
        viewController.dataSourceController = scenario.makeController()

        assertSnapshot(of: viewController, as: .image(perceptualPrecision: 0.98), named: scenario.rawValue)
    }
}
