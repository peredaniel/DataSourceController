//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing
import UIKit

@MainActor
@Suite("Table view controller")
struct TableDataSourceControllerTests {
    @Test("Headers and footers are the table's section titles")
    func titles() async {
        let controller = TableDataSourceController()
        await controller.apply(animated: false) {
            Section("Devices", footer: "3 devices") { ListItem("row") }
            Section {}
        }
        let tableView = controller.tableView

        #expect(tableView.dataSource?.tableView?(tableView, titleForHeaderInSection: 0) == "Devices")
        #expect(tableView.dataSource?.tableView?(tableView, titleForFooterInSection: 0) == "3 devices")
        #expect(tableView.dataSource?.tableView?(tableView, titleForHeaderInSection: 1) == nil)
        #expect(tableView.dataSource?.tableView?(tableView, titleForHeaderInSection: 5) == nil)
    }

    @Test("Changed rows are reconfigured in the same cell")
    func reconfigure() async throws {
        let harness = TableHarness()
        await harness.show([Section { BadgeRow(id: 1, badge: "Old") }], animated: false)
        let cell = try #require(harness.controller.tableView.cellForRow(at: [0, 0]) as? BadgeTableCell)

        await harness.show([Section { BadgeRow(id: 1, badge: "New") }], animated: true)

        #expect(harness.controller.tableView.cellForRow(at: [0, 0]) === cell)
        #expect(cell.textLabel?.text == "New")
    }

    @Test("An existing table view gets the controller as data source and delegate")
    func existingTableView() async {
        let tableView = UITableView(frame: .zero, style: .plain)
        let controller = TableDataSourceController(tableView: tableView)
        await controller.apply(animated: false) { Section { ListItem("row") } }

        #expect(controller.tableView === tableView)
        #expect(tableView.delegate === controller)
        #expect(tableView.numberOfRows(inSection: 0) == 1)
    }

    @Test("Separators are hidden while the empty view shows, then restored")
    func emptyView() async {
        let controller = TableDataSourceController()
        let tableView = controller.tableView
        tableView.separatorStyle = .singleLine
        controller.emptyView = UIView()
        #expect(tableView.separatorStyle == .none)
        #expect(controller.emptyView?.isHidden == false)

        await controller.apply(animated: false) { Section { ListItem("row") } }
        #expect(tableView.separatorStyle == .singleLine)
        #expect(controller.emptyView?.isHidden == true)

        await controller.apply(animated: false) { Section {} }
        #expect(tableView.separatorStyle == .none)
        await controller.apply(animated: false) { Section { ListItem("row") } }
        #expect(tableView.separatorStyle == .singleLine)
    }
}
