//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import SnapshotTesting
import Testing

@MainActor
@Suite("UITableView data source", SnapshotReference.trait)
struct UITableViewDataSourceTests {
    @Test("Renders the expected table", arguments: SnapshotScenario.allCases)
    func rendering(scenario: SnapshotScenario) {
        let viewController = MockTableViewController()
        viewController.dataSourceController = scenario.makeController()

        assertSnapshot(of: viewController, as: .image(perceptualPrecision: 0.98), named: scenario.rawValue)
    }
}
