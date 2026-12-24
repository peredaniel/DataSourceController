//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import Foundation
import Observation

/// The app's state, shared by every screen. Lists bound to it with `bind` update by themselves
/// whenever a property they read changes.
@MainActor @Observable
final class Catalog {
    private let allProducts: [Product]
    private(set) var deleted: Set<Product.ID> = []
    private(set) var favorites: Set<Product.ID> = []
    /// Options chosen on the detail screen, by product and variant name.
    private(set) var selectedOptions: [Product.ID: [String: String]] = [:]

    var searchText = ""
    var showsOnlyFavorites = false

    init(products: [Product]) {
        allProducts = products
    }

    static func load() -> Catalog {
        guard let url = Bundle.main.url(forResource: "Products", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(ProductFile.self, from: data)
        else {
            preconditionFailure("Products.json is missing or invalid")
        }
        return Catalog(products: file.products)
    }

    /// The products to show, after deletions, the favorites filter and the search.
    var products: [Product] {
        allProducts.filter { product in
            !deleted.contains(product.id)
                && (!showsOnlyFavorites || favorites.contains(product.id))
                && (searchText.isEmpty || product.name.localizedCaseInsensitiveContains(searchText))
        }
    }

    /// ``products`` grouped by category, leaving out empty categories.
    var productsByCategory: [(category: Category, products: [Product])] {
        let products = products
        return Category.allCases.compactMap { category in
            let inCategory = products.filter { $0.category == category }
            return inCategory.isEmpty ? nil : (category, inCategory)
        }
    }

    var productCount: Int {
        allProducts.count - deleted.count
    }

    func product(withID id: Product.ID) -> Product? {
        allProducts.first { $0.id == id }
    }

    func isFavorite(_ product: Product) -> Bool {
        favorites.contains(product.id)
    }

    func toggleFavorite(_ product: Product) {
        if favorites.remove(product.id) == nil {
            favorites.insert(product.id)
        }
    }

    func delete(_ product: Product) {
        deleted.insert(product.id)
        favorites.remove(product.id)
    }

    func restoreDeleted() {
        deleted.removeAll()
    }

    func selectedOption(for variant: Variant, of product: Product) -> String? {
        selectedOptions[product.id]?[variant.name]
    }

    func select(_ option: String, for variant: Variant, of product: Product) {
        selectedOptions[product.id, default: [:]][variant.name] = option
    }
}
