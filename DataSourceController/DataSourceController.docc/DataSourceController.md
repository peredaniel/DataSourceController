# ``DataSourceController``

SwiftUI-style declarative lists for UIKit, built on diffable data sources.

## Overview

DataSourceController lets you describe the contents of a `UICollectionView` or `UITableView`
the way you would describe a SwiftUI `List`: sections and rows built with `if`, `for` and
``ForEach``, and rows that are plain values. The controller turns that description into a
diffable data source snapshot, so every update animates insertions, deletions and moves, and
rows whose content changed are reconfigured in place.

```swift
let list = DataSourceController(layout: .list(appearance: .insetGrouped))

list.bind { [unowned self] in
    Section("Devices") {
        ForEach(model.devices) { device in
            ListItem(id: device.id, text: device.name, systemImage: "iphone")
                .onSelect { [unowned self] in show(device) }
                .swipeActions { [unowned self] in [deleteAction(for: device)] }
        }
    }
}
```

``DataSourceController/bind(animated:_:)`` tracks the `@Observable` state the closure reads, and
updates the list whenever it changes. There's no `reloadData()` to call and no index paths to
keep in sync.

![The example app's catalog: products grouped by category in an inset grouped list.](catalog.png)

Use DataSourceController when a screen is built in UIKit and you want SwiftUI's way of
describing lists without rewriting it in SwiftUI: an existing UIKit app, a list that needs
`UICollectionView` features SwiftUI doesn't offer, or a team adopting `@Observable` models
before adopting SwiftUI views. If you're writing a new screen in SwiftUI, use `List`.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:UpdatingLists>
- ``DataSourceController/DataSourceController``
- ``TableDataSourceController``

### Describing content

- ``Section``
- ``ForEach``
- ``SectionBuilder``
- ``RowBuilder``
- ``ListSection``
- ``ListForEach``

### Rows

- <doc:DefiningRows>
- ``ListRow``
- ``ListItem``
- ``ContentConfigurationRow``
- ``CollectionCellRow``
- ``TableCellRow``
- ``RowAccessory``

### Actions

- ``ActionRow``
- ``SwipeEdge``

### Migrating

- <doc:MigratingFrom1x>
