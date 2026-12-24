# Defining Rows

Show your own content with content configurations, SwiftUI views or custom cells.

## Overview

A row is a value that conforms to ``ListRow``: it's `Identifiable`, so the list can follow it
across updates, and `Hashable`, so the list can tell when its content changed. You don't
conform to ``ListRow`` directly, but to one of the protocols that say how the row is shown.

| Protocol | Shows | Works in |
|:---|:---|:---|
| ``ContentConfigurationRow`` | A `UIContentConfiguration` | Collection and table views |
| ``CollectionCellRow`` | A custom `UICollectionViewCell` | Collection views |
| ``TableCellRow`` | A custom `UITableViewCell` | Table views |

The controller registers and dequeues cells itself. There are no reuse identifiers to keep in
sync.

### Content configuration rows

``ContentConfigurationRow`` is the most flexible option, and the one ``ListItem`` uses. The row
returns a content configuration, and the controller shows it in a list cell:

```swift
struct ContactRow: ContentConfigurationRow {
    let contact: Contact

    var id: Contact.ID { contact.id }
    var accessories: [RowAccessory] { [.disclosureIndicator] }

    func makeContentConfiguration() -> any UIContentConfiguration {
        var configuration = UIListContentConfiguration.subtitleCell()
        configuration.text = contact.name
        configuration.secondaryText = contact.email
        configuration.image = UIImage(systemName: "person.crop.circle")
        return configuration
    }
}
```

The same row works in a ``DataSourceController/DataSourceController`` and a
``TableDataSourceController``.

Because `UIHostingConfiguration` is a content configuration too, a row can show a SwiftUI view:

```swift
struct ScoreRow: ContentConfigurationRow {
    let player: Player

    var id: Player.ID { player.id }

    func makeContentConfiguration() -> any UIContentConfiguration {
        UIHostingConfiguration {
            HStack {
                Text(player.name)
                Spacer()
                Gauge(value: player.score) { EmptyView() }
                    .gaugeStyle(.accessoryLinearCapacity)
                    .frame(width: 80)
            }
        }
    }
}
```

> Note: DataSourceController's ``Section`` and ``ForEach`` share their names with SwiftUI's, and
> `DataSourceController.Section` refers to a member of the controller class rather than the
> module. The simplest fix is to keep rows that use SwiftUI in files of their own, apart from the
> code that builds sections. If one file needs both, declare aliases in a file that doesn't
> import SwiftUI, such as `typealias ListSection = Section`, or use a module selector,
> `DataSourceController::Section`, if your compiler supports them.

### Custom cell rows

To reuse a cell class you already have, conform to ``CollectionCellRow`` or ``TableCellRow``
and name the cell type. The controller creates the cell and passes it to `configure(_:)`:

```swift
struct ProductTileRow: CollectionCellRow {
    let product: Product
    let isFavorite: Bool

    var id: Product.ID { product.id }

    func configure(_ cell: ProductTileCell) {
        cell.nameLabel.text = product.name
        cell.priceLabel.text = product.price
        cell.favoriteView.isHidden = !isFavorite
    }
}
```

A row can conform to both protocols to be shown in either kind of list. A row shown in a list
it doesn't support, such as a ``CollectionCellRow`` in a table view, appears as a red cell that
names the problem, so the mistake is easy to spot.

### Identity and content

The list compares rows in two ways:

- **`id`** decides identity. A row whose `id` is new is inserted, and one whose `id` is gone is
  deleted. Identifiers must be unique within the list; duplicates are dropped and logged. Two
  different row types can use the same identifiers without clashing.
- **`==`** decides content. When a row keeps its `id` but compares unequal to its previous
  value, the controller reconfigures its cell in place.

So keep everything the cell shows in the row's stored properties, as `isFavorite` is above, and
let Swift synthesize `Hashable`. A row that reads its state from elsewhere when it configures
the cell won't update when that state changes.

## See Also

- ``ListItem``
- ``RowAccessory``
