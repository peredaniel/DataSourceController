//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Observation
import UIKit

struct Device: Hashable, Sendable {
    let id: Int
    var name: String
}

extension Device {
    static let all = [
        Device(id: 1, name: "iPhone"),
        Device(id: 2, name: "iPad"),
        Device(id: 3, name: "Mac")
    ]
}

/// A row with a custom collection view cell.
struct BadgeRow: CollectionCellRow, TableCellRow {
    let id: Int
    var badge: String

    func configure(_ cell: BadgeCollectionCell) {
        cell.label.text = badge
    }

    func configure(_ cell: BadgeTableCell) {
        cell.textLabel?.text = badge
    }
}

final class BadgeCollectionCell: UICollectionViewCell {
    let label = UILabel()
}

final class BadgeTableCell: UITableViewCell {}

/// A row that only a table view can show.
struct TableOnlyRow: TableCellRow {
    let id: Int

    func configure(_: UITableViewCell) {}
}

@MainActor @Observable
final class DeviceStore {
    var devices = Device.all
    var showsFooter = false
}

final class ScrollRecorder: NSObject, UICollectionViewDelegate, UITableViewDelegate {
    var scrollCount = 0

    func scrollViewDidScroll(_: UIScrollView) {
        scrollCount += 1
    }
}

extension ResolvedContent {
    /// The text of each row, for rows that are `ListItem<Int>` or `ListItem<String>`.
    var texts: [[String]] {
        sections.map { section in
            section.rowIDs.compactMap { id in
                switch rows[id]?.row {
                case let item as ListItem<Int>: item.text
                case let item as ListItem<String>: item.text
                default: nil
                }
            }
        }
    }
}

/// Puts a view in a window-sized frame and lays it out, so its visible cells exist.
@MainActor
func layOut(_ view: UIView) {
    view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
    view.layoutIfNeeded()
}

/// Waits for main actor tasks, such as an observation-triggered update, to run.
@MainActor
func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<100 where !condition() {
        try? await Task.sleep(for: .milliseconds(10))
    }
}
