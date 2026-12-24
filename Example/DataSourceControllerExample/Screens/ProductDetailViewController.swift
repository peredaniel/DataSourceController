//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import UIKit

/// A product's details in a table view: one section per variant, with the chosen option checked.
final class ProductDetailViewController: UIViewController {
    private let productID: Product.ID
    private let catalog: Catalog
    private let list = TableDataSourceController(style: .insetGrouped)

    init(product: Product, catalog: Catalog) {
        productID = product.id
        self.catalog = catalog
        super.init(nibName: nil, bundle: nil)
        title = product.name
        navigationItem.largeTitleDisplayMode = .never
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
        if let product = catalog.product(withID: productID) {
            Section(id: "summary") {
                ListItem(
                    id: "summary",
                    text: product.name,
                    secondaryText: "\(product.category.title) · \(product.price)",
                    systemImage: product.category.systemImage
                )
                ListItem(
                    id: "favorite",
                    text: "Favorite",
                    systemImage: catalog.isFavorite(product) ? "star.fill" : "star",
                    accessories: catalog.isFavorite(product) ? [.checkmark] : []
                )
                .onSelect { [catalog] in catalog.toggleFavorite(product) }
            }

            ForEach(product.variants) { variant in
                Section(id: variant.name, header: variant.name) {
                    ForEach(variant.options) { option in
                        let isSelected = catalog.selectedOption(for: variant, of: product) == option
                        ListItem(id: "\(variant.name).\(option)", text: option, accessories: isSelected ? [.checkmark] : [])
                            .onSelect { [catalog] in catalog.select(option, for: variant, of: product) }
                    }
                }
            }

            if product.variants.isEmpty {
                Section(id: "no-variants", footer: "This product comes in a single configuration.") {}
            }
        }
    }
}
