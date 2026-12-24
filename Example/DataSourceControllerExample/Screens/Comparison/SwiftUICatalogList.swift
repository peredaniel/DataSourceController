//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import SwiftUI

/// The SwiftUI half of the comparison. Compare `body` with `UIKitCatalogViewController.content`.
///
/// This file doesn't import DataSourceController, so `Section` and `ForEach` are SwiftUI's.
struct SwiftUICatalogList: View {
    let catalog: Catalog

    var body: some View {
        List {
            ForEach(catalog.productsByCategory, id: \.category) { category, products in
                Section(category.title) {
                    ForEach(products) { product in
                        Button {
                            catalog.toggleFavorite(product)
                        } label: {
                            Label {
                                Text(product.name).foregroundStyle(.primary)
                            } icon: {
                                Image(systemName: catalog.isFavorite(product) ? "star.fill" : "star")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
