//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import UIKit

/// The whole catalog in a collection view list: searchable, filterable, with swipe actions and
/// context menus. Every change goes through the model; the list follows on its own.
final class CatalogViewController: UIViewController {
    private let catalog: Catalog
    private let list = DataSourceController(layout: .list(appearance: .insetGrouped))
    private let searchController = UISearchController()
    private let emptyView = UIContentUnavailableView(configuration: .empty())

    init(catalog: Catalog) {
        self.catalog = catalog
        super.init(nibName: nil, bundle: nil)
        title = "Catalog"
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        embed(list.collectionView)

        searchController.searchResultsUpdater = self
        searchController.searchBar.text = catalog.searchText
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false

        let filter = UIBarButtonItem(image: UIImage(systemName: "star"), primaryAction: UIAction { [unowned self] _ in
            catalog.showsOnlyFavorites.toggle()
        })
        navigationItem.rightBarButtonItem = filter

        // The list shows `emptyView` whenever it has no rows.
        list.emptyView = emptyView

        // The bound closure can update other views too: it reruns whenever anything it read
        // changes, here the favorites filter and the search text as well as the products.
        list.bind { [unowned self] in
            filter.image = UIImage(systemName: catalog.showsOnlyFavorites ? "star.fill" : "star")
            emptyView.configuration = emptyConfiguration
            return content
        }
    }

    @SectionBuilder private var content: [Section] {
        ForEach(catalog.productsByCategory) { category, products in
            Section(id: category, header: category.title, footer: "\(products.count) products") {
                ForEach(products) { product in
                    ProductRow(product: product, isFavorite: catalog.isFavorite(product))
                        .onSelect { [unowned self] in showDetail(for: product) }
                        .swipeActions(edge: .leading) { [unowned self] in [favoriteAction(for: product)] }
                        .swipeActions(edge: .trailing) { [unowned self] in [deleteAction(for: product)] }
                        .contextMenu { [unowned self] in menu(for: product) }
                }
            }
        }
    }

    private var emptyConfiguration: UIContentUnavailableConfiguration {
        if !catalog.searchText.isEmpty {
            return .search()
        }
        var configuration = UIContentUnavailableConfiguration.empty()
        configuration.image = UIImage(systemName: catalog.showsOnlyFavorites ? "star" : "tray")
        configuration.text = catalog.showsOnlyFavorites ? "No Favorites" : "No Products"
        configuration.secondaryText = catalog.showsOnlyFavorites
            ? "Swipe a product to the right to make it a favorite."
            : "Restore deleted products from the start screen."
        return configuration
    }

    private func showDetail(for product: Product) {
        navigationController?.pushViewController(
            ProductDetailViewController(product: product, catalog: catalog),
            animated: true
        )
    }

    private func favoriteAction(for product: Product) -> UIContextualAction {
        let isFavorite = catalog.isFavorite(product)
        let action = UIContextualAction(style: .normal, title: isFavorite ? "Unfavorite" : "Favorite") { [catalog] _, _, done in
            catalog.toggleFavorite(product)
            done(true)
        }
        action.image = UIImage(systemName: isFavorite ? "star.slash" : "star.fill")
        action.backgroundColor = .systemYellow
        return action
    }

    private func deleteAction(for product: Product) -> UIContextualAction {
        let action = UIContextualAction(style: .destructive, title: "Delete") { [catalog] _, _, done in
            catalog.delete(product)
            done(true)
        }
        action.image = UIImage(systemName: "trash")
        return action
    }

    private func menu(for product: Product) -> UIMenu {
        let isFavorite = catalog.isFavorite(product)
        return UIMenu(title: product.name, children: [
            UIAction(
                title: isFavorite ? "Unfavorite" : "Favorite",
                image: UIImage(systemName: isFavorite ? "star.slash" : "star")
            ) { [catalog] _ in catalog.toggleFavorite(product) },
            UIAction(title: "Delete", image: UIImage(systemName: "trash"), attributes: .destructive) { [catalog] _ in
                catalog.delete(product)
            }
        ])
    }
}

extension CatalogViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        // Setting an observable property notifies observers even when the value is the same.
        let text = searchController.searchBar.text ?? ""
        if catalog.searchText != text {
            catalog.searchText = text
        }
    }
}
