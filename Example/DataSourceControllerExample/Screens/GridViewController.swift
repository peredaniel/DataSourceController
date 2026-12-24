//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import UIKit

/// The catalog in a grid: a custom compositional layout with custom cells. Deleting or
/// favoriting a product anywhere else in the app updates this screen too.
final class GridViewController: UIViewController {
    private let catalog: Catalog
    private lazy var list = DataSourceController(layout: .custom(Self.makeLayout()))

    init(catalog: Catalog) {
        self.catalog = catalog
        super.init(nibName: nil, bundle: nil)
        title = "Grid"
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        list.collectionView.backgroundColor = .systemGroupedBackground
        embed(list.collectionView)
        list.bind { [unowned self] in content }
    }

    @SectionBuilder private var content: [Section] {
        ForEach(catalog.productsByCategory) { category, products in
            Section(id: category, header: category.title) {
                ForEach(products) { product in
                    ProductTileRow(product: product, isFavorite: catalog.isFavorite(product))
                        .onSelect { [unowned self] in
                            navigationController?.pushViewController(
                                ProductDetailViewController(product: product, catalog: catalog),
                                animated: true
                            )
                        }
                        .contextMenu { [catalog] in
                            UIMenu(children: [
                                UIAction(title: catalog.isFavorite(product) ? "Unfavorite" : "Favorite") { _ in
                                    catalog.toggleFavorite(product)
                                }
                            ])
                        }
                }
            }
        }
    }

    /// Two columns on iPhone, more as the width grows, with a header per section.
    private static func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { _, environment in
            let columns = max(2, Int(environment.container.effectiveContentSize.width / 180))
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1 / CGFloat(columns)),
                heightDimension: .fractionalHeight(1)
            ))
            item.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6)
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(160)),
                repeatingSubitem: item,
                count: columns
            )
            let section = NSCollectionLayoutSection(group: group)
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 10, bottom: 16, trailing: 10)
            section.boundarySupplementaryItems = [NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(44)),
                elementKind: UICollectionView.elementKindSectionHeader,
                alignment: .top
            )]
            return section
        }
    }
}
