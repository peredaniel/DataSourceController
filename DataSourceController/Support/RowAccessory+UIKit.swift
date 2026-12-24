//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

@MainActor
extension RowAccessory {
    var cellAccessory: UICellAccessory {
        switch self {
        case .disclosureIndicator: .disclosureIndicator()
        case .checkmark: .checkmark()
        }
    }

    var tableAccessoryType: UITableViewCell.AccessoryType {
        switch self {
        case .disclosureIndicator: .disclosureIndicator
        case .checkmark: .checkmark
        }
    }
}

@MainActor
enum UnsupportedRow {
    /// Content for a row whose type the list can't display, so the mistake is visible on screen.
    static func contentConfiguration(for row: (any ListRow)?, in listName: String) -> UIListContentConfiguration {
        var configuration = UIListContentConfiguration.cell()
        configuration.text = if let row {
            "\(type(of: row)) can't be shown in a \(listName)"
        } else {
            "Missing row"
        }
        configuration.textProperties.color = .white
        configuration.textProperties.numberOfLines = 0
        return configuration
    }
}
