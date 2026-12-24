# Changelog

All notable changes to this project are documented in this file. The project follows
[Semantic Versioning](https://semver.org).

## 2.0.0 (unreleased)

A rewrite. Lists are described declaratively, the way SwiftUI describes them, and updated
through diffable data sources. Nothing from 1.x remains; see
[Migrating from 1.x](https://peredaniel.github.io/DataSourceController/documentation/datasourcecontroller/migratingfrom1x)
for how a screen moves over, or stay on the [`1.x` branch](https://github.com/peredaniel/DataSourceController/tree/1.x).

### Added

- `DataSourceController`, which drives a `UICollectionView` with a list or a custom layout, and
  `TableDataSourceController`, which drives a `UITableView`. Both take the same content.
- `Section` and `ForEach`, built with result builders that support `if`, `switch` and `for`.
  The aliases `ListSection` and `ListForEach` avoid ambiguity with SwiftUI's types of the same
  names.
- Rows as values: the ready-made `ListItem`, and the `ContentConfigurationRow`,
  `CollectionCellRow` and `TableCellRow` protocols for content configurations, SwiftUI views
  through `UIHostingConfiguration`, and custom cells. Cells are registered automatically.
- `bind(animated:_:)`, which keeps a list in sync with `@Observable` state, and
  `apply(animated:_:)`, which shows content once.
- Animated updates: rows are inserted, deleted and moved by identity, and rows whose content
  changed are reconfigured in place.
- `onSelect`, `swipeActions(edge:_:)` and `contextMenu` row modifiers.
- `emptyView`, shown while a list has no rows.
- `collectionViewDelegate` and `tableViewDelegate`, which receive the delegate callbacks the
  controller doesn't handle.
- DocC documentation with getting-started, rows, updates and migration guides.
- An example app with an `@Observable` model shared by several screens, and a UIKit and SwiftUI
  side-by-side comparison.

### Changed

- Requires iOS 17 and Xcode 16 or later, and is built in the Swift 6 language mode with strict
  concurrency checking.
- Tests use Swift Testing, with snapshot tests of rendered lists.
- Continuous integration runs on GitHub Actions.

### Removed

- The 1.x API: `CellDataController`, `CellView`, `register(dataController:for:)`,
  `SectionDataModel`, `SectionDataController`, `DataSourceControllerDelegate`, and the row and
  section mutation methods.
- CocoaPods and Carthage support. The package is distributed through Swift Package Manager
  only.

## 1.2.0 (2021-10-08)

### Added

- `init(row:delegate:)` convenience initializer.

### Removed

- `backgroundMessageLabel(for:)` delegate method, deprecated in 1.1.0. Use
  `backgroundEmptyView(for:)` instead.

## 1.1.0 (2019-10-11)

### Added

- `backgroundEmptyView(for:)` delegate method, to show any view while a list has no rows.

### Deprecated

- `backgroundMessageLabel(for:)` delegate method.

## 1.0.0 (2019-09-25)

First release.
