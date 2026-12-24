# DataSourceController

[![CI](https://github.com/peredaniel/DataSourceController/actions/workflows/ci.yml/badge.svg?branch=master)](https://github.com/peredaniel/DataSourceController/actions/workflows/ci.yml)
[![Documentation](https://img.shields.io/badge/docs-DocC-blue)](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](https://swift.org)
[![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue)](https://developer.apple.com/ios/)
[![Swift Package Manager](https://img.shields.io/badge/SPM-compatible-brightgreen)](https://swift.org/package-manager/)
[![License: MIT](https://img.shields.io/github/license/peredaniel/DataSourceController)](LICENSE)

**SwiftUI-style declarative lists for UIKit**, built on diffable data sources.

Describe a `UICollectionView` or `UITableView` the way you'd describe a SwiftUI `List`, bind it
to an `@Observable` model, and let every change animate on its own.

```swift
let list = DataSourceController(layout: .list(appearance: .insetGrouped))

list.bind { [unowned self] in
    Section("Devices") {
        ForEach(store.devices) { device in
            ListItem(id: device.id, text: device.name, systemImage: "iphone")
                .onSelect { [unowned self] in show(device) }
                .swipeActions { [unowned self] in [deleteAction(for: device)] }
        }
    }
    if !store.archived.isEmpty {
        Section(id: "archived", header: "Archived") {
            ForEach(store.archived) { ListItem(id: $0.id, text: $0.name) }
        }
    }
}
```

Delete a device from `store` and its row animates out. Archive one and the Archived section
animates in. There's no `reloadData()`, no index path bookkeeping and no cell registration.

| List with search and swipe actions | Custom layout and cells | The same list in UIKit and SwiftUI |
|:---:|:---:|:---:|
| ![Catalog](Documentation/Images/catalog.png) | ![Grid](Documentation/Images/grid.png) | ![Comparison](Documentation/Images/comparison.png) |

## Features

- **Declarative content.** `Section` and `ForEach` with result builders, so `if`, `switch` and
  `for` decide what's shown.
- **Observation.** `bind` re-evaluates the content whenever `@Observable` state it read
  changes, coalescing bursts of changes into one update.
- **Correct animations.** Every update is a diffable data source snapshot: rows are inserted,
  deleted and moved by identity, and rows whose content changed are reconfigured in place,
  without a reload.
- **Rows are values.** Use the ready-made `ListItem`, return any `UIContentConfiguration`
  (including `UIHostingConfiguration` for SwiftUI cells), or configure your own cell class.
- **Actions as modifiers.** `onSelect`, `swipeActions` and `contextMenu`.
- **Collection and table views.** `DataSourceController` and `TableDataSourceController` take
  the same content, and existing views can be adopted one screen at a time.
- **Swift 6.** Built in the Swift 6 language mode with strict concurrency checking, and tested
  with Swift Testing and snapshot tests.

## When to use it

Use DataSourceController when a screen is built in UIKit and you want SwiftUI's way of
describing lists without rewriting the screen in SwiftUI:

- An existing UIKit app, especially one moving its state to `@Observable` models.
- Lists that need `UICollectionView` features or performance that SwiftUI doesn't offer.
- Teams adopting SwiftUI gradually, who want the same mental model on both sides.

If you're writing a new screen in SwiftUI, use `List`. DataSourceController doesn't try to
replace it.

## Installation

Add the package in Xcode with File > Add Package Dependencies, using the URL
`https://github.com/peredaniel/DataSourceController.git`, or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/peredaniel/DataSourceController.git", from: "2.0.0")
]
```

Requires iOS 17 and Xcode 16 or later.

## Documentation

The [documentation](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/)
covers the whole API, with guides to:

- [Getting started](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/gettingstarted)
- [Defining rows](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/definingrows),
  including custom cells and SwiftUI content
- [Updating lists](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/updatinglists)
  with `apply` and `bind`
- [Migrating from 1.x](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/migratingfrom1x)

You can also build it locally in Xcode with Product > Build Documentation.

## Example app

Open `Example/DataSourceControllerExample.xcodeproj` and run the `DataSourceControllerExample`
scheme. One `@Observable` catalog drives every screen, so a change made on one, such as a
favorite or a deletion, shows up on the others:

- **Menu:** a table view whose footer counts products and favorites as they change.
- **Catalog:** a collection view list with search, a favorites filter, swipe actions, context
  menus and an empty state.
- **Product detail:** a table view with selectable options.
- **Grid:** a custom compositional layout with custom cells.
- **UIKit and SwiftUI:** the same list built both ways, side by side, on the same model.

## Migrating from 1.x

Version 2.0 is a rewrite with a new API. The
[migration guide](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/migratingfrom1x)
maps each 1.x concept to its replacement, and the [CHANGELOG](CHANGELOG.md) lists what changed.

To stay on 1.x, which supports iOS 10 and later, pin your dependency to version `1.2.0` or to
the [`1.x` branch](https://github.com/peredaniel/DataSourceController/tree/1.x), where its
documentation lives:

```swift
.package(url: "https://github.com/peredaniel/DataSourceController.git", .upToNextMinor(from: "1.2.0"))
```

## Contributing

Issues and pull requests are welcome. Please open an issue first to discuss larger changes.

Tests run with Xcode's test action on the `DataSourceController` scheme. Snapshot tests are
recorded on the reference simulator used in CI, an iPhone 17 Pro with iOS 26.5, and skip on
other simulators.

Code is formatted with [SwiftFormat](https://github.com/nicklockwood/SwiftFormat), using the
rules in `.swiftformat`. Before pushing, run:

```sh
swiftformat .
```

CI checks formatting with `swiftformat --lint .`.

## License

DataSourceController is available under the MIT license. See [LICENSE](LICENSE) for details.
