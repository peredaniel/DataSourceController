//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing
import UIKit

@MainActor
@Suite("Table view controller")
struct TableDataSourceControllerTests {
    let controller = TableDataSourceController(style: .insetGrouped)
    var tableView: UITableView { controller.tableView }

    @Test("Applying sections shows their rows and titles")
    func apply() async throws {
        await controller.apply(animated: false) {
            Section("Devices", footer: "3 devices") {
                ForEach(Device.all) { ListItem(id: $0.id, text: $0.name, accessories: [.checkmark]) }
            }
            Section { BadgeRow(id: 1, badge: "New") }
        }
        layOut(tableView)

        #expect(tableView.numberOfSections == 2)
        #expect(tableView.numberOfRows(inSection: 0) == 3)
        #expect(tableView.dataSource?.tableView?(tableView, titleForHeaderInSection: 0) == "Devices")
        #expect(tableView.dataSource?.tableView?(tableView, titleForFooterInSection: 0) == "3 devices")
        #expect(tableView.dataSource?.tableView?(tableView, titleForHeaderInSection: 1) == nil)

        let cell = try #require(tableView.cellForRow(at: [0, 2]))
        #expect((cell.contentConfiguration as? UIListContentConfiguration)?.text == "Mac")
        #expect(cell.accessoryType == .checkmark)

        let badge = try #require(tableView.cellForRow(at: [1, 0]) as? BadgeTableCell)
        #expect(badge.textLabel?.text == "New")
    }

    @Test("Swipe actions come from the row")
    func swipeActions() async throws {
        await controller.apply(animated: false) {
            Section {
                ListItem("Swipeable").swipeActions {
                    [UIContextualAction(style: .destructive, title: "Delete") { _, _, done in done(true) }]
                }
                ListItem("Static")
            }
        }

        let configuration = try #require(
            controller.tableView(tableView, trailingSwipeActionsConfigurationForRowAt: [0, 0])
        )
        #expect(configuration.actions.map(\.title) == ["Delete"])
        #expect(controller.tableView(tableView, leadingSwipeActionsConfigurationForRowAt: [0, 0]) == nil)
        #expect(controller.tableView(tableView, trailingSwipeActionsConfigurationForRowAt: [0, 1]) == nil)
    }

    @Test("Separators are hidden while the empty view shows")
    func emptyView() async {
        tableView.separatorStyle = .singleLine
        controller.emptyView = UIView()
        #expect(tableView.separatorStyle == .none)

        await controller.apply(animated: false) { Section { ListItem("row") } }
        #expect(tableView.separatorStyle == .singleLine)
        #expect(controller.emptyView?.isHidden == true)
    }
}
