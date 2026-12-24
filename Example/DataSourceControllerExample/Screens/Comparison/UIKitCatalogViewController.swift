//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import UIKit

/// The UIKit half of the comparison. Compare `content` with `SwiftUICatalogList.body`.
final class UIKitCatalogViewController: UIViewController {
    private let catalog: Catalog
    private let list = DataSourceController(layout: .list(appearance: .insetGrouped))

    init(catalog: Catalog) {
        self.catalog = catalog
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        embed(list.collectionView)
        list.bind { [unowned self] in content }
    }

    @SectionBuilder private var content: [Section] {
        ForEach(catalog.productsByCategory) { category, products in
            Section(id: category, header: category.title) {
                ForEach(products) { product in
                    ListItem(
                        id: product.id,
                        text: product.name,
                        systemImage: catalog.isFavorite(product) ? "star.fill" : "star"
                    )
                    .onSelect { [catalog] in catalog.toggleFavorite(product) }
                }
            }
        }
    }
}
