//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

/// A ready-made row with the standard list cell look: text, optional secondary text, an optional
/// image and accessories.
///
/// ```swift
/// Section("Devices") {
///     ForEach(devices) { device in
///         ListItem(id: device.id, text: device.name, secondaryText: device.model, systemImage: "iphone")
///             .onSelect { show(device) }
///     }
/// }
/// ```
public struct ListItem<ID: Hashable & Sendable>: ContentConfigurationRow {
    public var id: ID
    public var text: String
    public var secondaryText: String?
    public var image: UIImage?
    public var accessories: [RowAccessory]

    public init(
        id: ID,
        text: String,
        secondaryText: String? = nil,
        image: UIImage? = nil,
        accessories: [RowAccessory] = []
    ) {
        self.id = id
        self.text = text
        self.secondaryText = secondaryText
        self.image = image
        self.accessories = accessories
    }

    /// Creates an item that shows an SF Symbol.
    public init(
        id: ID,
        text: String,
        secondaryText: String? = nil,
        systemImage: String,
        accessories: [RowAccessory] = []
    ) {
        self.init(
            id: id,
            text: text,
            secondaryText: secondaryText,
            image: UIImage(systemName: systemImage),
            accessories: accessories
        )
    }

    @MainActor
    public func makeContentConfiguration() -> any UIContentConfiguration {
        var configuration = UIListContentConfiguration.cell()
        configuration.text = text
        configuration.secondaryText = secondaryText
        configuration.image = image
        return configuration
    }
}

public extension ListItem where ID == String {
    /// Creates an item identified by its text.
    init(
        _ text: String,
        secondaryText: String? = nil,
        image: UIImage? = nil,
        accessories: [RowAccessory] = []
    ) {
        self.init(id: text, text: text, secondaryText: secondaryText, image: image, accessories: accessories)
    }
}
