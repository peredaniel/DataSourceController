//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing
import UIKit

@MainActor
@Suite("Collection view controller")
struct DataSourceControllerTests {
    /// Stands in for `UICollectionLayoutListConfiguration.Appearance`, which isn't `Sendable`.
    enum Appearance: CaseIterable, Sendable {
        case plain, grouped, insetGrouped

        var value: UICollectionLayoutListConfiguration.Appearance {
            switch self {
            case .plain: .plain
            case .grouped: .grouped
            case .insetGrouped: .insetGrouped
            }
        }
    }

    @Test("Headers and footers use the list's appearance", arguments: Appearance.allCases)
    func supplementaryStyle(appearance: Appearance) async throws {
        let controller = DataSourceController(layout: .list(appearance: appearance.value))
        await controller.apply(animated: false) { Section("Header", footer: "Footer") { ListItem("row") } }
        layOut(controller.collectionView)

        let header = try #require(controller.collectionView.supplementaryView(
            forElementKind: UICollectionView.elementKindSectionHeader,
            at: [0, 0]
        ) as? UICollectionViewListCell)
        let configuration = try #require(header.contentConfiguration as? UIListContentConfiguration)
        let expected: UIListContentConfiguration = appearance == .plain ? .plainHeader() : .groupedHeader()
        #expect(configuration.text == "Header")
        #expect(configuration.textProperties.font == expected.textProperties.font)
    }

    @Test("Adding a header to an existing section shows it")
    func headerAppears() async {
        let harness = CollectionHarness()
        await harness.show([Section(id: 1) { ListItem("row") }], animated: false)
        #expect(harness.displayedSections().first?.header == nil)

        await harness.show([Section(id: 1, header: "Now with header") { ListItem("row") }], animated: true)
        #expect(harness.displayedSections().first?.header == "Now with header")

        await harness.show([Section(id: 1) { ListItem("row") }], animated: true)
        #expect(harness.displayedSections().first?.header == nil)
    }

    @Test("Changed rows are reconfigured in the same cell")
    func reconfigure() async throws {
        let harness = CollectionHarness()
        await harness.show([Section { BadgeRow(id: 1, badge: "Old") }], animated: false)
        let cell = try #require(harness.controller.collectionView.cellForItem(at: [0, 0]) as? BadgeCollectionCell)

        await harness.show([Section { BadgeRow(id: 1, badge: "New") }], animated: true)

        #expect(harness.controller.collectionView.cellForItem(at: [0, 0]) === cell)
        #expect(cell.label.text == "New")
    }

    @Test("A custom layout gets headers and footers through the standard element kinds")
    func customLayout() async {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 100, height: 44)
        layout.headerReferenceSize = CGSize(width: 390, height: 30)
        let controller = DataSourceController(layout: .custom(layout))
        await controller.apply(animated: false) {
            Section("Grid") { ForEach(0..<6) { ListItem(id: $0, text: "\($0)") } }
        }
        layOut(controller.collectionView)

        #expect(controller.collectionView.collectionViewLayout === layout)
        #expect(controller.collectionView.numberOfItems(inSection: 0) == 6)
        let header = controller.collectionView.supplementaryView(
            forElementKind: UICollectionView.elementKindSectionHeader,
            at: [0, 0]
        ) as? UICollectionViewListCell
        #expect((header?.contentConfiguration as? UIListContentConfiguration)?.text == "Grid")
    }

    @Test("An existing collection view keeps its layout and gets the controller as data source and delegate")
    func existingCollectionView() async {
        let layout = UICollectionViewFlowLayout()
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        let controller = DataSourceController(collectionView: collectionView)
        await controller.apply(animated: false) { Section { ListItem("row") } }

        #expect(controller.collectionView === collectionView)
        #expect(collectionView.collectionViewLayout === layout)
        #expect(collectionView.delegate === controller)
        #expect(collectionView.numberOfItems(inSection: 0) == 1)
    }

    @Test("sections returns the content last applied")
    func currentSections() async {
        let controller = DataSourceController()
        await controller.apply(animated: false) {
            Section("A") { ListItem("a") }
            Section("B") {}
        }
        #expect(controller.sections.map(\.header) == ["A", "B"])
    }

    @Test("Duplicate identifiers are dropped instead of crashing the data source")
    func duplicates() async {
        let harness = CollectionHarness()
        await harness.show([
            Section(id: 1) { ListItem(id: 1, text: "kept")
                ListItem(id: 1, text: "dropped")
            },
            Section(id: 1) { ListItem(id: 2, text: "dropped section") }
        ], animated: true)

        #expect(harness.displayedSections() == [DisplayedSection(header: nil, footer: nil, rows: [DisplayedRow(id: 1, text: "kept")])])
    }

    @Test("The empty view isn't covered by the list's background", arguments: [true, false])
    func emptyViewIsVisible(isPlain: Bool) async throws {
        let controller = DataSourceController(layout: .list(appearance: isPlain ? .plain : .insetGrouped))
        let emptyView = UIView()
        controller.emptyView = emptyView
        await controller.apply(animated: false) { Section("Header") {} }
        layOut(controller.collectionView)

        let collectionView = controller.collectionView
        let index = try #require(collectionView.subviews.firstIndex(of: emptyView))
        let opaqueViewsOnTop = collectionView.subviews[(index + 1)...].filter { view in
            !view.isHidden && view.frame.intersects(emptyView.frame)
                && (view.backgroundColor ?? .clear).cgColor.alpha > 0
        }
        #expect(opaqueViewsOnTop.isEmpty, "\(opaqueViewsOnTop)")
        #expect(collectionView.backgroundColor == (isPlain ? .systemBackground : .systemGroupedBackground))
    }

    @Test("The empty view shows only while there are no rows")
    func emptyView() async {
        let controller = DataSourceController()
        let emptyView = UIView()
        controller.emptyView = emptyView
        #expect(controller.collectionView.backgroundView === emptyView)
        #expect(!emptyView.isHidden)

        await controller.apply(animated: false) { Section { ListItem("row") } }
        #expect(emptyView.isHidden)

        await controller.apply(animated: false) { Section {} }
        #expect(!emptyView.isHidden, "a section without rows counts as empty")

        let replacement = UIView()
        controller.emptyView = replacement
        #expect(controller.collectionView.backgroundView === replacement)
        controller.emptyView = nil
        #expect(controller.collectionView.backgroundView == nil)
    }
}
