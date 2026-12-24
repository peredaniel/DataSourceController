# Updating Lists

Apply content once, or bind a list to observable state and let it follow every change.

## Overview

There are two ways to give a controller its content. Both take the same ``Section`` builder
syntax and animate the differences from what's shown.

### Applying content

``DataSourceController/DataSourceController/apply(animated:_:)`` shows the content you pass
and returns once the update has been applied:

```swift
await list.apply {
    Section("Results") {
        ForEach(results) { ListItem(id: $0.id, text: $0.title) }
    }
}
```

There's also a version that takes an array of sections, for content you build elsewhere. Use
`apply` when your state isn't observable, or when you decide when updates happen, such as after
a network request finishes.

### Binding to observable state

``DataSourceController/DataSourceController/bind(animated:_:)`` takes a closure instead of
content. The controller runs it once, without animation, and records every `@Observable`
property the closure reads. When any of them changes, the closure runs again and the list is
updated:

```swift
list.bind { [unowned self] in
    ForEach(store.categories) { category in
        Section(id: category.id, header: category.name) {
            ForEach(store.items(in: category)) { item in
                ListItem(id: item.id, text: item.name)
            }
        }
    }
}
```

Updates are coalesced. The closure runs again in a new main actor task after the code that made
the change has finished, so many changes made together, such as in a loop, produce a single
update.

The closure is ordinary code, so it can update other views from the same state. The example
app's catalog screen updates its filter button and its empty view this way:

```swift
list.bind { [unowned self] in
    filterButton.image = UIImage(systemName: catalog.showsOnlyFavorites ? "star.fill" : "star")
    emptyView.configuration = emptyConfiguration
    return content
}
```

Here `content` is a computed property marked `@SectionBuilder`, which keeps the binding
closure short:

```swift
@SectionBuilder private var content: [Section] {
    ForEach(catalog.productsByCategory) { category, products in
        Section(id: category, header: category.title) {
            ForEach(products) { ListItem(id: $0.id, text: $0.name) }
        }
    }
}
```

Calling `bind` again replaces the previous binding, and
``DataSourceController/DataSourceController/unbind()`` stops it. The controller keeps the
closure until then, so capture its owner weakly or unowned.

> Tip: Setting an `@Observable` property notifies observers even when the new value equals the
> old one. If a property is set often with the same value, such as search text from a search
> controller, compare before assigning to avoid needless updates.

### Showing an empty state

Set ``DataSourceController/DataSourceController/emptyView`` to show a view whenever the list
has no rows. `UIContentUnavailableView` works well:

```swift
list.emptyView = UIContentUnavailableView(configuration: .search())
```

### Receiving other delegate callbacks

The controller is its collection view's delegate, so it can handle selection, swipe actions and
context menus for rows that have them. For any other callback, such as scroll events, set
``DataSourceController/DataSourceController/collectionViewDelegate``, or
``TableDataSourceController/tableViewDelegate`` for a table view. That delegate also receives
selection and context menu callbacks for rows without their own actions.

### Using a custom layout

``DataSourceController/DataSourceController/Layout/list(appearance:)`` creates a list layout
that shows section headers and footers and supports swipe actions. For a grid or any other
layout, pass ``DataSourceController/DataSourceController/Layout/custom(_:)``. Headers and
footers are then shown in supplementary views of kinds
`UICollectionView.elementKindSectionHeader` and `UICollectionView.elementKindSectionFooter`, so
add boundary supplementary items of those kinds to your layout to show them. Swipe actions need
the list layout.

## See Also

- <doc:GettingStarted>
- ``SectionBuilder``
