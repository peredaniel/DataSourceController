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

/// A row with custom cells for both kinds of list.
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

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .systemOrange
        label.font = .preferredFont(forTextStyle: .headline)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            label.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class BadgeTableCell: UITableViewCell {
    override init(style _: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: .default, reuseIdentifier: reuseIdentifier)
        backgroundColor = .systemOrange
        textLabel?.textColor = .white
        textLabel?.font = .preferredFont(forTextStyle: .headline)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// A row that only a table view can show.
struct TableOnlyRow: TableCellRow {
    let id: Int

    func configure(_ cell: UITableViewCell) {
        var configuration = UIListContentConfiguration.cell()
        configuration.text = "Table-only row"
        cell.contentConfiguration = configuration
    }
}

/// A row that only a collection view can show.
struct CollectionOnlyRow: CollectionCellRow {
    let id: Int

    func configure(_ cell: UICollectionViewListCell) {
        var configuration = UIListContentConfiguration.cell()
        configuration.text = "Collection-only row"
        cell.contentConfiguration = configuration
    }
}

/// A row that conforms to every row protocol, to check which one each controller uses.
struct EverythingRow: ContentConfigurationRow, CollectionCellRow, TableCellRow {
    let id: Int

    func makeContentConfiguration() -> any UIContentConfiguration {
        var configuration = UIListContentConfiguration.cell()
        configuration.text = "content configuration"
        return configuration
    }

    func configure(_ cell: BadgeCollectionCell) {
        cell.label.text = "custom cell"
    }

    func configure(_ cell: BadgeTableCell) {
        cell.textLabel?.text = "custom cell"
    }
}

/// A second row type that uses the same cell class as ``BadgeRow``.
struct OtherBadgeRow: CollectionCellRow, TableCellRow {
    let id: Int

    func configure(_ cell: BadgeCollectionCell) {
        cell.label.text = "other \(id)"
    }

    func configure(_ cell: BadgeTableCell) {
        cell.textLabel?.text = "other \(id)"
    }
}

@MainActor @Observable
final class DeviceStore {
    var devices = Device.all
    var showsFooter = false
    var unrelated = 0
    var selected: Device?
}

@MainActor @Observable
final class Parent {
    var child = DeviceStore()
}

/// An observable object changed off the main actor in tests. Unchecked: each test writes it once.
@Observable
final class Flag: @unchecked Sendable {
    var isOn = false
}

/// A delegate that records the callbacks forwarded to it.
final class DelegateRecorder: NSObject, UICollectionViewDelegate, UITableViewDelegate {
    var scrollCount = 0
    var selectedIndexPaths: [IndexPath] = []

    func scrollViewDidScroll(_: UIScrollView) {
        scrollCount += 1
    }

    func collectionView(_: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selectedIndexPaths.append(indexPath)
    }

    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedIndexPaths.append(indexPath)
    }
}

/// A delegate that only handles scrolling.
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

/// Gives a view a frame tall enough for every cell in the tests to be visible, and lays it out.
@MainActor
func layOut(_ view: UIView, height: CGFloat = 3000) {
    view.frame = CGRect(x: 0, y: 0, width: 390, height: height)
    view.layoutIfNeeded()
}

/// Waits for main actor tasks, such as an observation-triggered update, to run.
@MainActor
func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<100 where !condition() {
        try? await Task.sleep(for: .milliseconds(10))
    }
}

/// Lets pending main actor tasks run, for checking that something did *not* happen.
@MainActor
func settle() async {
    try? await Task.sleep(for: .milliseconds(50))
}
