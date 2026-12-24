# Getting Started

Add the package, show a list, and keep it in sync with an observable model.

## Overview

This guide builds a small settings-style screen: a list of devices that can be selected and
deleted, with a section that only appears while some devices are archived.

### Add the package

In Xcode, choose File > Add Package Dependencies and enter the repository URL:

```
https://github.com/peredaniel/DataSourceController.git
```

Or add it to the dependencies in your `Package.swift`:

```swift
.package(url: "https://github.com/peredaniel/DataSourceController.git", from: "2.0.0")
```

DataSourceController needs iOS 17 or later, for the Observation framework.

### Create a controller

``DataSourceController/DataSourceController`` drives a collection view, and
``TableDataSourceController`` drives a table view. Both take the same content, so the rest of
this guide works with either.

The controller can create its collection view for you, with the standard list layout:

```swift
import DataSourceController
import UIKit

final class DevicesViewController: UIViewController {
    private let list = DataSourceController(layout: .list(appearance: .insetGrouped))

    override func viewDidLoad() {
        super.viewDidLoad()
        list.collectionView.frame = view.bounds
        list.collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(list.collectionView)
    }
}
```

To use a collection view you already have, such as one from a storyboard, pass it to
``DataSourceController/DataSourceController/init(collectionView:)``. The controller keeps its
layout.

### Describe the content

Content is a list of ``Section`` values, each with rows. ``ListItem`` is a ready-made row with
the standard list cell look:

```swift
await list.apply {
    Section("Devices") {
        ListItem(id: 1, text: "iPhone", systemImage: "iphone")
        ListItem(id: 2, text: "iPad", systemImage: "ipad")
    }
}
```

Sections and rows are built with the same syntax as SwiftUI views. Use ``ForEach`` to make one
row per element of a collection, and `if`, `switch` and `for` to decide what's shown:

```swift
await list.apply {
    Section("Devices", footer: "\(devices.count) devices") {
        ForEach(devices) { device in
            ListItem(id: device.id, text: device.name, secondaryText: device.model)
        }
    }
    if !archived.isEmpty {
        Section(id: "archived", header: "Archived") {
            ForEach(archived) { device in
                ListItem(id: device.id, text: device.name)
            }
        }
    }
}
```

Every row has an `id`. When you apply new content, rows that keep their `id` stay in place or
move, rows with a new `id` are inserted, and rows whose `id` is gone are deleted, all animated.
A row that keeps its `id` but whose content changed, such as a new name, is reconfigured
without being reloaded.

Sections are identified by their position unless you give them an `id`. Give an `id` to a
section that can appear, disappear or move, like the archived section above, so it animates
correctly.

### Respond to the user

Attach actions to rows with modifiers:

```swift
ForEach(devices) { device in
    ListItem(id: device.id, text: device.name, accessories: [.disclosureIndicator])
        .onSelect { [unowned self] in show(device) }
        .swipeActions { [unowned self] in [deleteAction(for: device)] }
        .contextMenu { [unowned self] in menu(for: device) }
}
```

Only rows with ``ListRow/onSelect(_:)`` can be selected. Actions aren't part of a row's
identity or content, so adding or changing them never reloads the row.

### Bind the list to a model

Calling ``DataSourceController/DataSourceController/apply(animated:_:)`` after every change
works, but it's easy to forget one. Instead, keep the state in an `@Observable` model and bind
the list to it:

```swift
@MainActor @Observable
final class DeviceStore {
    var devices: [Device] = []
    var archived: [Device] = []

    func delete(_ device: Device) {
        devices.removeAll { $0.id == device.id }
    }
}

override func viewDidLoad() {
    super.viewDidLoad()
    // ...
    list.bind { [unowned self] in
        Section("Devices") {
            ForEach(store.devices) { device in
                ListItem(id: device.id, text: device.name)
                    .swipeActions { [unowned self] in [deleteAction(for: device)] }
            }
        }
    }
}
```

``DataSourceController/DataSourceController/bind(animated:_:)`` runs the closure once, and
again whenever an observable property it read changes. Deleting a device from the store is
enough to animate its row out of the list, on every screen that shows it.

The controller keeps the closure for as long as it's bound, so capture `self` weakly or
unowned, as above, to avoid a reference cycle.

## See Also

- <doc:UpdatingLists>
- <doc:DefiningRows>
