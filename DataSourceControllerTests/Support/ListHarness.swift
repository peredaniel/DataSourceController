//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Testing
import UIKit

struct DisplayedRow: Equatable, CustomStringConvertible {
    let id: Int
    let text: String?

    var description: String {
        "\(id): \(text ?? "nil")"
    }
}

struct DisplayedSection: Equatable {
    let header: String?
    let footer: String?
    let rows: [DisplayedRow]
}

/// The two controllers, so tests that apply to both can run against each.
enum ControllerKind: CaseIterable, CustomTestStringConvertible {
    case collection
    case table

    var testDescription: String {
        switch self {
        case .collection: "collection view"
        case .table: "table view"
        }
    }

    @MainActor
    func makeHarness() -> any ListHarness {
        switch self {
        case .collection: CollectionHarness()
        case .table: TableHarness()
        }
    }
}

/// Drives either controller and reads back what its view displays.
@MainActor
protocol ListHarness {
    var view: UIView { get }
    func apply(_ sections: [Section], animated: Bool) async
    func row(at indexPath: IndexPath) -> (any ListRow)?
    /// Reads the visible cells, headers and footers. Call ``layOut(_:height:)`` first.
    func displayedSections() -> [DisplayedSection]
}

extension ListHarness {
    /// Applies `sections` in a window, so animated updates really animate, then lays out.
    func show(_ sections: [Section], animated: Bool) async {
        await apply(sections, animated: animated)
        layOut(view)
    }
}

@MainActor
final class CollectionHarness: ListHarness {
    let controller = DataSourceController(layout: .list(appearance: .insetGrouped))
    private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 3000))

    init() {
        window.addSubview(controller.collectionView)
        window.isHidden = false
    }

    var view: UIView { controller.collectionView }

    func apply(_ sections: [Section], animated: Bool) async {
        await controller.apply(sections, animated: animated)
    }

    func row(at indexPath: IndexPath) -> (any ListRow)? {
        controller.row(at: indexPath)
    }

    func displayedSections() -> [DisplayedSection] {
        let collectionView = controller.collectionView
        return (0..<collectionView.numberOfSections).map { section in
            DisplayedSection(
                header: text(of: collectionView.supplementaryView(
                    forElementKind: UICollectionView.elementKindSectionHeader,
                    at: [section, 0]
                )),
                footer: text(of: collectionView.supplementaryView(
                    forElementKind: UICollectionView.elementKindSectionFooter,
                    at: [section, 0]
                )),
                rows: (0..<collectionView.numberOfItems(inSection: section)).map { item in
                    let indexPath = IndexPath(item: item, section: section)
                    return DisplayedRow(
                        id: (controller.row(at: indexPath) as? ListItem<Int>)?.id ?? -1,
                        text: text(of: collectionView.cellForItem(at: indexPath))
                    )
                }
            )
        }
    }

    private func text(of view: UICollectionReusableView?) -> String? {
        guard let cell = view as? UICollectionViewListCell else { return nil }
        return (cell.contentConfiguration as? UIListContentConfiguration)?.text
    }
}

@MainActor
final class TableHarness: ListHarness {
    let controller = TableDataSourceController(style: .insetGrouped)
    private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 3000))

    init() {
        window.addSubview(controller.tableView)
        window.isHidden = false
    }

    var view: UIView { controller.tableView }

    func apply(_ sections: [Section], animated: Bool) async {
        await controller.apply(sections, animated: animated)
    }

    func row(at indexPath: IndexPath) -> (any ListRow)? {
        controller.row(at: indexPath)
    }

    func displayedSections() -> [DisplayedSection] {
        let tableView = controller.tableView
        let dataSource = tableView.dataSource
        return (0..<tableView.numberOfSections).map { section in
            DisplayedSection(
                header: dataSource?.tableView?(tableView, titleForHeaderInSection: section),
                footer: dataSource?.tableView?(tableView, titleForFooterInSection: section),
                rows: (0..<tableView.numberOfRows(inSection: section)).map { row in
                    let indexPath = IndexPath(row: row, section: section)
                    let cell = tableView.cellForRow(at: indexPath)
                    return DisplayedRow(
                        id: (controller.row(at: indexPath) as? ListItem<Int>)?.id ?? -1,
                        text: (cell?.contentConfiguration as? UIListContentConfiguration)?.text
                    )
                }
            )
        }
    }
}
