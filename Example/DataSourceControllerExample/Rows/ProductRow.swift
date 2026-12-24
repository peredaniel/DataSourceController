//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import UIKit

/// A product in a list. A `ContentConfigurationRow`, so it works in table and collection views.
///
/// It holds only values, so the list can tell what changed: when a product becomes a favorite,
/// its row compares unequal to the previous one and the cell is reconfigured in place.
struct ProductRow: ContentConfigurationRow {
    let product: Product
    let isFavorite: Bool

    var id: Product.ID { product.id }
    var accessories: [RowAccessory] { [.disclosureIndicator] }

    func makeContentConfiguration() -> any UIContentConfiguration {
        var configuration = UIListContentConfiguration.subtitleCell()
        configuration.text = product.name
        configuration.secondaryText = isFavorite ? "\(product.price) · ★ Favorite" : product.price
        configuration.image = UIImage(systemName: product.category.systemImage)
        return configuration
    }
}
