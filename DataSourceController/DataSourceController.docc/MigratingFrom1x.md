# Migrating from 1.x

Move a list from the 1.x data controllers to declarative content.

## Overview

Version 2.0 is a rewrite. Version 1.x was a `UITableViewDataSource` and
`UICollectionViewDataSource` that you mutated one row or section at a time. In 2.0, you
describe the whole list and the controller works out what changed. Nothing from 1.x remains,
so a screen moves over in one go, but the work is mostly deleting code.

If you can't migrate yet, pin your dependency to the
[`1.x` branch](https://github.com/peredaniel/DataSourceController/tree/1.x) or to version
`1.2.0`:

```swift
.package(url: "https://github.com/peredaniel/DataSourceController.git", .upToNextMinor(from: "1.2.0"))
```

Version 2.0 needs iOS 17 and Xcode 16 or later, and is distributed through Swift Package Manager only.

### Concepts

| 1.x | 2.0 |
|:---|:---|
| `CellDataController` plus a `CellView` cell | A row: ``ListItem``, a ``ContentConfigurationRow``, or a ``CollectionCellRow`` or ``TableCellRow`` with its cell |
| `register(dataController:for:)` | Nothing: each row knows how it's shown |
| Reuse identifiers and cell registration | Nothing: the controller registers cells |
| `Section(sectionData:rows:)` with a `SectionDataModel` | `Section(header, footer:) { rows }` |
| Rows as `[Any]` model objects | Rows as typed values, built with ``ForEach``, `if` and `for` |
| `tableView.dataSource = controller` | ``TableDataSourceController/tableView``, or ``TableDataSourceController/init(tableView:)`` for an existing table view |
| `add`, `update` and `remove` calls with `notify:` | ``DataSourceController/DataSourceController/apply(animated:_:)`` or ``DataSourceController/DataSourceController/bind(animated:_:)`` |
| `dataSourceWasMutated` delegate calls, then reloading by hand | Nothing: updates animate on their own |
| `backgroundEmptyView(for:)` | ``DataSourceController/DataSourceController/emptyView`` |
| `modelObject(at:)` | ``DataSourceController/DataSourceController/row(at:)`` |
| `tableView(_:didSelectRowAt:)` in your view controller | ``ListRow/onSelect(_:)`` on the row |

### An example

A 1.x table view needed a data controller, a cell that read it, a registration and manual
updates:

```swift
struct DeviceDataController: CellDataController {
    let reuseIdentifier = "deviceCell"
    let name: String

    static func populate(with model: Any) -> CellDataController {
        DeviceDataController(name: (model as? Device)?.name ?? "")
    }
}

extension DeviceCell: CellView {
    func configure(with dataController: CellDataController) {
        guard let controller = dataController as? DeviceDataController else { return }
        nameLabel.text = controller.name
    }
}

// In the view controller:
dataSourceController = DataSourceController(rows: devices, delegate: self)
dataSourceController.register(dataController: DeviceDataController.self, for: Device.self)
tableView.dataSource = dataSourceController

func delete(at indexPath: IndexPath) {
    dataSourceController.remove(rowAt: indexPath, notify: true)
}

func dataSourceWasMutated(_: DataSourceController, rows: [IndexPath]) {
    tableView.reloadData()
}
```

In 2.0, the list is a function of the model:

```swift
let list = TableDataSourceController(tableView: tableView)

list.bind { [unowned self] in
    Section {
        ForEach(store.devices) { device in
            ListItem(id: device.id, text: device.name)
                .swipeActions { [unowned self] in [deleteAction(for: device)] }
        }
    }
}
```

Deleting the device from `store` removes the row, with an animation.

To keep a custom cell like `DeviceCell`, make a row for it instead of using ``ListItem``:

```swift
struct DeviceRow: TableCellRow {
    let device: Device

    var id: Device.ID { device.id }

    func configure(_ cell: DeviceCell) {
        cell.nameLabel.text = device.name
    }
}
```

Cells are created in code, with `init(style:reuseIdentifier:)` for table view cells and
`init(frame:)` for collection view cells. Cells designed in a storyboard or XIB need their
layout moved to code, or their content moved to a ``ContentConfigurationRow``.

### Collection view headers

In 1.x, collection view headers and footers were rows whose model conformed to
`SectionDataModelType`. In 2.0, a ``Section``'s `header` and `footer` are shown by the list
layout, or, with a custom layout, by the section header and footer supplementary views. See
<doc:UpdatingLists>.
