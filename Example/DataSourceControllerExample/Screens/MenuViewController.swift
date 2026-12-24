//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import UIKit

/// The app's start screen: a table view whose subtitles follow the catalog as it changes.
final class MenuViewController: UIViewController {
    private let catalog: Catalog
    private let list = TableDataSourceController(style: .insetGrouped)

    init(catalog: Catalog) {
        self.catalog = catalog
        super.init(nibName: nil, bundle: nil)
        title = "DataSourceController"
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        embed(list.tableView)
        list.bind { [unowned self] in content }
    }

    @SectionBuilder private var content: [Section] {
        let summary = "\(catalog.productCount) products, \(catalog.favorites.count) favorites"

        Section("UIKit lists", footer: summary) {
            ListItem(
                id: "catalog",
                text: "Catalog",
                secondaryText: "List layout, search, swipe actions and context menus",
                systemImage: "list.bullet",
                accessories: [.disclosureIndicator]
            )
            .onSelect { [unowned self] in show(CatalogViewController(catalog: catalog)) }

            ListItem(
                id: "grid",
                text: "Grid",
                secondaryText: "Custom layout and custom cells",
                systemImage: "square.grid.2x2",
                accessories: [.disclosureIndicator]
            )
            .onSelect { [unowned self] in show(GridViewController(catalog: catalog)) }
        }

        Section("Compare", footer: "Both lists share one @Observable model, so a change in one shows in the other.") {
            ListItem(
                id: "comparison",
                text: "UIKit and SwiftUI",
                secondaryText: "The same list, built both ways",
                systemImage: "rectangle.split.2x1",
                accessories: [.disclosureIndicator]
            )
            .onSelect { [unowned self] in show(ComparisonViewController(catalog: catalog)) }
        }

        if !catalog.deleted.isEmpty {
            Section(id: "restore") {
                ListItem(
                    id: "restore",
                    text: "Restore \(catalog.deleted.count) deleted products",
                    systemImage: "arrow.uturn.backward"
                )
                .onSelect { [unowned self] in catalog.restoreDeleted() }
            }
        }
    }

    private func show(_ viewController: UIViewController) {
        navigationController?.pushViewController(viewController, animated: true)
    }
}
