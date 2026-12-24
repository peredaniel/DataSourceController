//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import SnapshotTesting
import Testing
import UIKit

@MainActor
@Suite("Rendering", SnapshotReference.trait)
struct SnapshotTests {
    @Test("A collection view renders the expected list", arguments: SnapshotScenario.allCases)
    func collectionView(scenario: SnapshotScenario) async {
        let controller = DataSourceController(layout: .list(appearance: scenario.isPlain ? .plain : .insetGrouped))
        controller.emptyView = scenario.makeEmptyView()
        await controller.apply(scenario.sections, animated: false)

        assertSnapshot(
            of: ListHostViewController(listView: controller.collectionView),
            as: .image(perceptualPrecision: 0.98),
            named: scenario.rawValue
        )
    }

    @Test("A table view renders the expected list", arguments: SnapshotScenario.allCases)
    func tableView(scenario: SnapshotScenario) async {
        let controller = TableDataSourceController(style: scenario.isPlain ? .plain : .insetGrouped)
        controller.emptyView = scenario.makeEmptyView()
        await controller.apply(scenario.sections, animated: false)

        assertSnapshot(
            of: ListHostViewController(listView: controller.tableView),
            as: .image(perceptualPrecision: 0.98),
            named: scenario.rawValue
        )
    }
}
