//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing
import UIKit

/// What 1.x covered with its data controller registration tests: each row type gets the right
/// cell, with nothing registered by hand.
@MainActor
@Suite("Row types and cells")
struct RowTypeTests {
    @Test("A collection view prefers a row's custom cell over its content configuration")
    func collectionPrecedence() async throws {
        let harness = CollectionHarness()
        await harness.show([Section { EverythingRow(id: 1) }], animated: false)

        let cell = try #require(harness.controller.collectionView.cellForItem(at: [0, 0]) as? BadgeCollectionCell)
        #expect(cell.label.text == "custom cell")
    }

    @Test("A table view prefers a row's custom cell over its content configuration")
    func tablePrecedence() async throws {
        let harness = TableHarness()
        await harness.show([Section { EverythingRow(id: 1) }], animated: false)

        let cell = try #require(harness.controller.tableView.cellForRow(at: [0, 0]) as? BadgeTableCell)
        #expect(cell.textLabel?.text == "custom cell")
    }

    @Test("Row types that share a cell class each configure their own cells")
    func sharedCellClass() async {
        let collection = CollectionHarness()
        let table = TableHarness()
        let sections = [Section { BadgeRow(id: 1, badge: "badge")
            OtherBadgeRow(id: 1)
        }]
        await collection.show(sections, animated: false)
        await table.show(sections, animated: false)

        let collectionView = collection.controller.collectionView
        #expect((collectionView.cellForItem(at: [0, 0]) as? BadgeCollectionCell)?.label.text == "badge")
        #expect((collectionView.cellForItem(at: [0, 1]) as? BadgeCollectionCell)?.label.text == "other 1")
        let tableView = table.controller.tableView
        #expect((tableView.cellForRow(at: [0, 0]) as? BadgeTableCell)?.textLabel?.text == "badge")
        #expect((tableView.cellForRow(at: [0, 1]) as? BadgeTableCell)?.textLabel?.text == "other 1")
    }

    @Test("A row the collection view can't show gets an error cell naming its type")
    func collectionUnsupported() async throws {
        let harness = CollectionHarness()
        await harness.show([Section { TableOnlyRow(id: 1)
            ListItem("fine")
        }], animated: false)

        let cell = try #require(harness.controller.collectionView.cellForItem(at: [0, 0]) as? UICollectionViewListCell)
        let text = (cell.contentConfiguration as? UIListContentConfiguration)?.text
        #expect(text == "TableOnlyRow can't be shown in a UICollectionView")
        #expect(cell.backgroundConfiguration?.backgroundColor == .systemRed)
        #expect(harness.displayedSections()[0].rows[1].text == "fine")
    }

    @Test("A row the table view can't show gets an error cell naming its type")
    func tableUnsupported() async throws {
        let harness = TableHarness()
        await harness.show([Section { CollectionOnlyRow(id: 1)
            ListItem("fine")
        }], animated: false)

        let cell = try #require(harness.controller.tableView.cellForRow(at: [0, 0]))
        let text = (cell.contentConfiguration as? UIListContentConfiguration)?.text
        #expect(text == "CollectionOnlyRow can't be shown in a UITableView")
        #expect(cell.backgroundColor == .systemRed)
        #expect(harness.displayedSections()[0].rows[1].text == "fine")
    }

    @Test("A reused cell no longer shows a previous row's accessories or error state")
    func cellReuse() async throws {
        let harness = CollectionHarness()
        await harness.show([Section { ListItem(id: 1, text: "checked", accessories: [.checkmark]) }], animated: false)
        await harness.show([Section { ListItem(id: 2, text: "plain") }], animated: false)

        let cell = try #require(harness.controller.collectionView.cellForItem(at: [0, 0]) as? UICollectionViewListCell)
        #expect(cell.accessories.isEmpty)
    }

    @Test("Accessories map to collection view cell accessories and table view accessory types")
    func accessories() async {
        let collection = CollectionHarness()
        let table = TableHarness()
        let sections = [Section {
            ListItem(id: 1, text: "disclosure", accessories: [.disclosureIndicator])
            ListItem(id: 2, text: "checkmark", accessories: [.checkmark])
            ListItem(id: 3, text: "none")
        }]
        await collection.show(sections, animated: false)
        await table.show(sections, animated: false)

        let collectionView = collection.controller.collectionView
        let counts = (0..<3).map { (collectionView.cellForItem(at: [0, $0]) as? UICollectionViewListCell)?.accessories.count }
        #expect(counts == [1, 1, 0])
        let tableView = table.controller.tableView
        let types = (0..<3).map { tableView.cellForRow(at: [0, $0])?.accessoryType }
        #expect(types == [.disclosureIndicator, .checkmark, UITableViewCell.AccessoryType.none])
    }
}

@Suite("ListItem")
struct ListItemTests {
    @Test("Its content configuration shows its text, secondary text and image")
    @MainActor
    func contentConfiguration() throws {
        let item = ListItem(id: 1, text: "iPhone", secondaryText: "17 Pro", systemImage: "iphone")
        let configuration = try #require(item.makeContentConfiguration() as? UIListContentConfiguration)
        #expect(configuration.text == "iPhone")
        #expect(configuration.secondaryText == "17 Pro")
        #expect(configuration.image != nil)
    }

    @Test("An item created from its text is identified by it")
    func textIdentity() {
        #expect(ListItem("Settings").id == "Settings")
        #expect(ListItem("Settings") == ListItem(id: "Settings", text: "Settings"))
    }

    @Test("Items with the same id but different content are not equal")
    func contentEquality() {
        #expect(ListItem(id: 1, text: "a") != ListItem(id: 1, text: "b"))
        #expect(ListItem(id: 1, text: "a") != ListItem(id: 1, text: "a", accessories: [.checkmark]))
    }
}
