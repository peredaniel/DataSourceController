//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing
import UIKit

@MainActor
@Suite("Selection, swipe actions and context menus")
struct InteractionTests {
    private static func deleteAction() -> UIContextualAction {
        UIContextualAction(style: .destructive, title: "Delete") { _, _, done in done(true) }
    }

    @Test("Collection view: selecting a row calls its action and deselects it")
    func collectionSelection() async {
        let harness = CollectionHarness()
        var selected: [Int] = []
        await harness.show([Section {
            ListItem(id: 1, text: "selectable").onSelect { selected.append(1) }
            ListItem(id: 2, text: "static")
        }], animated: false)
        let collectionView = harness.controller.collectionView
        let controller = harness.controller

        #expect(controller.collectionView(collectionView, shouldHighlightItemAt: [0, 0]))
        #expect(!controller.collectionView(collectionView, shouldHighlightItemAt: [0, 1]))
        #expect(!controller.collectionView(collectionView, shouldSelectItemAt: [0, 1]))

        collectionView.selectItem(at: [0, 0], animated: false, scrollPosition: [])
        controller.collectionView(collectionView, didSelectItemAt: [0, 0])
        #expect(selected == [1])
        #expect(collectionView.indexPathsForSelectedItems?.isEmpty == true)
    }

    @Test("Table view: selecting a row calls its action and deselects it")
    func tableSelection() async {
        let harness = TableHarness()
        var selected: [Int] = []
        await harness.show([Section {
            ListItem(id: 1, text: "selectable").onSelect { selected.append(1) }
            ListItem(id: 2, text: "static")
        }], animated: false)
        let tableView = harness.controller.tableView
        let controller = harness.controller

        #expect(controller.tableView(tableView, shouldHighlightRowAt: [0, 0]))
        #expect(controller.tableView(tableView, willSelectRowAt: [0, 0]) == [0, 0])
        #expect(!controller.tableView(tableView, shouldHighlightRowAt: [0, 1]))
        #expect(controller.tableView(tableView, willSelectRowAt: [0, 1]) == nil)

        tableView.selectRow(at: [0, 0], animated: false, scrollPosition: .none)
        controller.tableView(tableView, didSelectRowAt: [0, 0])
        #expect(selected == [1])
        #expect(tableView.indexPathForSelectedRow == nil)
    }

    @Test("Rows without an action are selectable when the forwarded delegate handles selection")
    func forwardedSelection() async {
        let collection = CollectionHarness()
        let table = TableHarness()
        let recorder = DelegateRecorder()
        collection.controller.collectionViewDelegate = recorder
        table.controller.tableViewDelegate = recorder
        await collection.show([Section { ListItem("row") }], animated: false)
        await table.show([Section { ListItem("row") }], animated: false)

        let collectionView = collection.controller.collectionView
        #expect(collection.controller.collectionView(collectionView, shouldSelectItemAt: [0, 0]))
        collection.controller.collectionView(collectionView, didSelectItemAt: [0, 0])
        let tableView = table.controller.tableView
        #expect(table.controller.tableView(tableView, willSelectRowAt: [0, 0]) == [0, 0])
        table.controller.tableView(tableView, didSelectRowAt: [0, 0])

        #expect(recorder.selectedIndexPaths == [[0, 0], [0, 0]])
    }

    @Test("A row's own action takes precedence over the forwarded delegate")
    func actionOverDelegate() async {
        let harness = CollectionHarness()
        let recorder = DelegateRecorder()
        harness.controller.collectionViewDelegate = recorder
        var selected = false
        await harness.show([Section { ListItem("row").onSelect { selected = true } }], animated: false)

        harness.controller.collectionView(harness.controller.collectionView, didSelectItemAt: [0, 0])
        #expect(selected)
        #expect(recorder.selectedIndexPaths.isEmpty)
    }

    @Test("Table view: swipe actions come from the row's edge")
    func tableSwipeActions() async throws {
        let harness = TableHarness()
        await harness.show([Section {
            ListItem("trailing").swipeActions { [Self.deleteAction()] }
            ListItem("leading").swipeActions(edge: .leading) { [Self.deleteAction()] }
            ListItem("empty").swipeActions { [] }
        }], animated: false)
        let tableView = harness.controller.tableView
        let controller = harness.controller

        let trailing = try #require(controller.tableView(tableView, trailingSwipeActionsConfigurationForRowAt: [0, 0]))
        #expect(trailing.actions.map(\.title) == ["Delete"])
        #expect(controller.tableView(tableView, leadingSwipeActionsConfigurationForRowAt: [0, 0]) == nil)
        #expect(controller.tableView(tableView, leadingSwipeActionsConfigurationForRowAt: [0, 1]) != nil)
        #expect(controller.tableView(tableView, trailingSwipeActionsConfigurationForRowAt: [0, 1]) == nil)
        #expect(controller.tableView(tableView, trailingSwipeActionsConfigurationForRowAt: [0, 2]) == nil)
    }

    @Test("Swipe actions are built from the row's actions at the time of the swipe")
    func swipeConfiguration() {
        var actions = RowActions()
        actions.leadingSwipeActions = { [Self.deleteAction()] }
        #expect(actions.swipeActionsConfiguration(for: .leading)?.actions.count == 1)
        #expect(actions.swipeActionsConfiguration(for: .trailing) == nil)
    }

    @Test("A row's context menu is shown, and a nil menu shows none", arguments: ControllerKind.allCases)
    func contextMenu(kind: ControllerKind) async {
        let harness = kind.makeHarness()
        await harness.show([Section {
            ListItem("menu").contextMenu { UIMenu(children: [UIAction(title: "Copy") { _ in }]) }
            ListItem("nil menu").contextMenu { nil }
            ListItem("no menu")
        }], animated: false)

        let configurations = (0..<3).map { contextMenu(in: harness, at: [0, $0]) }
        #expect(configurations.map { $0 != nil } == [true, false, false])
    }

    private func contextMenu(in harness: any ListHarness, at indexPath: IndexPath) -> UIContextMenuConfiguration? {
        switch harness {
        case let harness as CollectionHarness:
            harness.controller.collectionView(
                harness.controller.collectionView,
                contextMenuConfigurationForItemsAt: [indexPath],
                point: .zero
            )
        case let harness as TableHarness:
            harness.controller.tableView(
                harness.controller.tableView,
                contextMenuConfigurationForRowAt: indexPath,
                point: .zero
            )
        default:
            nil
        }
    }

    @Test("Delegate callbacks the controller doesn't handle are forwarded")
    func delegateForwarding() {
        let collection = DataSourceController()
        let table = TableDataSourceController()
        let recorder = ScrollRecorder()
        collection.collectionViewDelegate = recorder
        table.tableViewDelegate = recorder

        collection.collectionView.delegate?.scrollViewDidScroll?(collection.collectionView)
        table.tableView.delegate?.scrollViewDidScroll?(table.tableView)
        #expect(recorder.scrollCount == 2)
    }

    @Test("Without a forwarded delegate, the controller doesn't claim methods it doesn't implement")
    func noForwarding() {
        let controller = DataSourceController()
        #expect(!controller.responds(to: #selector(UIScrollViewDelegate.scrollViewDidScroll(_:))))
        #expect(controller.responds(to: #selector(UICollectionViewDelegate.collectionView(_:didSelectItemAt:))))

        let recorder = ScrollRecorder()
        controller.collectionViewDelegate = recorder
        #expect(controller.responds(to: #selector(UIScrollViewDelegate.scrollViewDidScroll(_:))))
        controller.collectionViewDelegate = nil
        #expect(!controller.responds(to: #selector(UIScrollViewDelegate.scrollViewDidScroll(_:))))
    }

    @Test("A forwarded delegate is held weakly")
    func weakDelegate() {
        let controller = DataSourceController()
        weak var weakRecorder: ScrollRecorder?
        do {
            let recorder = ScrollRecorder()
            weakRecorder = recorder
            controller.collectionViewDelegate = recorder
        }
        #expect(weakRecorder == nil)
        #expect(controller.collectionViewDelegate == nil)
    }
}
