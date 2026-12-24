//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing
import UIKit

@MainActor
@Suite("Collection view controller")
struct DataSourceControllerTests {
    let controller = DataSourceController(layout: .list(appearance: .insetGrouped))
    var collectionView: UICollectionView { controller.collectionView }

    @Test("Applying sections shows their rows and headers")
    func apply() async throws {
        await controller.apply(animated: false) {
            Section("Devices", footer: "3 devices") {
                ForEach(Device.all) { ListItem(id: $0.id, text: $0.name, accessories: [.disclosureIndicator]) }
            }
            Section { BadgeRow(id: 1, badge: "New") }
        }
        layOut(collectionView)

        #expect(collectionView.numberOfSections == 2)
        #expect(collectionView.numberOfItems(inSection: 0) == 3)

        let cell = try #require(collectionView.cellForItem(at: [0, 1]) as? UICollectionViewListCell)
        #expect((cell.contentConfiguration as? UIListContentConfiguration)?.text == "iPad")
        #expect(cell.accessories.count == 1)

        let badge = try #require(collectionView.cellForItem(at: [1, 0]) as? BadgeCollectionCell)
        #expect(badge.label.text == "New")

        let header = collectionView.supplementaryView(
            forElementKind: UICollectionView.elementKindSectionHeader,
            at: [0, 0]
        ) as? UICollectionViewListCell
        #expect((header?.contentConfiguration as? UIListContentConfiguration)?.text == "Devices")
        #expect(collectionView.supplementaryView(
            forElementKind: UICollectionView.elementKindSectionHeader,
            at: [1, 0]
        ) == nil)
    }

    @Test("Changed rows are reconfigured in place")
    func reconfigure() async throws {
        await controller.apply(animated: false) { Section { BadgeRow(id: 1, badge: "Old") } }
        layOut(collectionView)
        let cell = try #require(collectionView.cellForItem(at: [0, 0]) as? BadgeCollectionCell)

        await controller.apply(animated: false) { Section { BadgeRow(id: 1, badge: "New") } }
        layOut(collectionView)

        #expect(collectionView.cellForItem(at: [0, 0]) === cell)
        #expect(cell.label.text == "New")
    }

    @Test("A row type the collection view can't show gets a visible error cell")
    func unsupportedRow() async throws {
        await controller.apply(animated: false) { Section { TableOnlyRow(id: 1) } }
        layOut(collectionView)

        let cell = try #require(collectionView.cellForItem(at: [0, 0]) as? UICollectionViewListCell)
        let text = (cell.contentConfiguration as? UIListContentConfiguration)?.text
        #expect(text?.contains("TableOnlyRow") == true)
    }

    @Test("Only rows with an onSelect action are selectable, and selecting calls it")
    func selection() async {
        var selected: [Int] = []
        await controller.apply(animated: false) {
            Section {
                ListItem(id: 1, text: "Selectable").onSelect { selected.append(1) }
                ListItem(id: 2, text: "Static")
            }
        }

        #expect(controller.collectionView(collectionView, shouldSelectItemAt: [0, 0]))
        #expect(!controller.collectionView(collectionView, shouldSelectItemAt: [0, 1]))
        controller.collectionView(collectionView, didSelectItemAt: [0, 0])
        #expect(selected == [1])
    }

    @Test("The empty view shows only while there are no rows")
    func emptyView() async {
        let emptyView = UIView()
        controller.emptyView = emptyView
        #expect(collectionView.backgroundView === emptyView)
        #expect(!emptyView.isHidden)

        await controller.apply(animated: false) { Section { ListItem("row") } }
        #expect(emptyView.isHidden)

        await controller.apply(animated: false) { Section {} }
        #expect(!emptyView.isHidden)
    }

    @Test("Delegate callbacks the controller doesn't handle are forwarded")
    func delegateForwarding() {
        let recorder = ScrollRecorder()
        controller.collectionViewDelegate = recorder
        collectionView.delegate?.scrollViewDidScroll?(collectionView)
        #expect(recorder.scrollCount == 1)
    }

    @Test("A bound list updates when observed state changes")
    func binding() async throws {
        let store = DeviceStore()
        controller.bind {
            Section(footer: store.showsFooter ? "Footer" : nil) {
                ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) }
            }
        }
        #expect(controller.sections.first?.rows.count == 3)

        store.devices.removeFirst()
        store.showsFooter = true
        await waitUntil { controller.sections.first?.footer != nil }

        #expect(controller.sections.first?.rows.count == 2)
        #expect(controller.sections.first?.footer == "Footer")

        controller.unbind()
        store.devices.removeAll()
        try await Task.sleep(for: .milliseconds(50))
        #expect(controller.sections.first?.rows.count == 2)
    }
}
