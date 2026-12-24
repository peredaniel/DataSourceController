//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

/// A value that describes one row of a list.
///
/// A row's `id` gives it a stable identity across updates: rows that keep their `id` are moved or
/// reconfigured in place, while new identifiers are inserted and missing ones are deleted. The
/// row's `Hashable` conformance describes its content: when a row keeps its `id` but compares
/// unequal to its previous value, its cell is reconfigured.
///
/// You don't conform to `ListRow` directly. Conform to one of the protocols that describe how the
/// row is displayed:
/// - ``ContentConfigurationRow``: the row provides a `UIContentConfiguration`, so it works in both
///   collection and table views. This covers `UIListContentConfiguration` and
///   `UIHostingConfiguration` (SwiftUI cells).
/// - ``CollectionCellRow``: the row configures a custom `UICollectionViewCell` subclass.
/// - ``TableCellRow``: the row configures a custom `UITableViewCell` subclass.
public protocol ListRow: Hashable, Identifiable where ID: Sendable {}

/// A row that describes its cell's content with a `UIContentConfiguration`.
///
/// The same row works with both ``DataSourceController`` and ``TableDataSourceController``. In a
/// collection view, it's shown in a `UICollectionViewListCell`; in a table view, in a plain
/// `UITableViewCell`.
public protocol ContentConfigurationRow: ListRow {
    /// Creates the content configuration for the row's cell.
    @MainActor func makeContentConfiguration() -> any UIContentConfiguration

    /// Standard accessories shown alongside the content. Defaults to none.
    var accessories: [RowAccessory] { get }
}

public extension ContentConfigurationRow {
    var accessories: [RowAccessory] { [] }
}

/// A row that configures a custom collection view cell.
///
/// The controller creates one `UICollectionView.CellRegistration` per row type, so there's
/// nothing to register by hand.
public protocol CollectionCellRow: ListRow {
    associatedtype CollectionCell: UICollectionViewCell

    /// Configures a dequeued cell to show this row.
    @MainActor func configure(_ cell: CollectionCell)
}

/// A row that configures a custom table view cell.
///
/// The controller registers the cell class once per row type, so there's nothing to register by
/// hand.
///
/// A row can conform to both this protocol and ``CollectionCellRow``, to be shown in either kind of
/// list.
public protocol TableCellRow: ListRow {
    associatedtype TableCell: UITableViewCell

    /// Configures a dequeued cell to show this row.
    @MainActor func configure(_ cell: TableCell)
}

/// A standard accessory shown at the trailing edge of a row.
public enum RowAccessory: Hashable, Sendable {
    case disclosureIndicator
    case checkmark
}
