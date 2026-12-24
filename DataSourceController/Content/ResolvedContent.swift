//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import OSLog
import UIKit

/// The identifier of a section in a diffable snapshot.
struct SectionID: Hashable, @unchecked Sendable {
    // Unchecked: `value` is only ever created from a `Sendable` value.
    private let value: AnyHashable

    init(_ value: some Hashable & Sendable) {
        self.value = AnyHashable(value)
    }

    static func position(_ index: Int) -> SectionID {
        SectionID(PositionalID(index: index))
    }

    private struct PositionalID: Hashable, Sendable {
        let index: Int
    }
}

/// The identifier of a row in a diffable snapshot: the row's type plus its `id`, so two row types
/// can use the same identifiers without clashing.
struct RowID: Hashable, @unchecked Sendable {
    // Unchecked: `value` is only ever created from a row's `Sendable` `id`.
    private let type: ObjectIdentifier
    private let value: AnyHashable

    init<Row: ListRow>(_ row: Row) {
        type = ObjectIdentifier(Row.self)
        value = AnyHashable(row.id)
    }
}

struct ResolvedRow {
    let id: RowID
    /// The row without any ``ActionRow`` wrapper.
    let row: any ListRow
    let actions: RowActions
    let content: AnyHashable
}

struct ResolvedSection: Equatable {
    let id: SectionID
    let header: String?
    let footer: String?
    let rowIDs: [RowID]
}

typealias ListSnapshot = NSDiffableDataSourceSnapshot<SectionID, RowID>

/// Sections flattened into what a diffable data source needs: unique identifiers, plus a lookup
/// from row identifier to row.
struct ResolvedContent {
    private(set) var sections: [ResolvedSection] = []
    private(set) var rows: [RowID: ResolvedRow] = [:]
    /// Rows and sections that were dropped because an earlier one had the same identity.
    private(set) var duplicates: [String] = []

    init() {}

    init(_ sections: [Section]) {
        var sectionIDs = Set<SectionID>()
        for (index, section) in sections.enumerated() {
            let id = switch section.identity {
            case .explicit(let id): id
            case .positional: SectionID.position(index)
            }
            guard sectionIDs.insert(id).inserted else {
                duplicates.append("section \(index) (\(section.header ?? "no header"))")
                continue
            }

            var rowIDs: [RowID] = []
            for row in section.rows {
                let resolved = Self.resolve(row)
                guard rows[resolved.id] == nil else {
                    duplicates.append("row \(row.id) of type \(type(of: resolved.row))")
                    continue
                }
                rows[resolved.id] = resolved
                rowIDs.append(resolved.id)
            }
            self.sections.append(
                ResolvedSection(id: id, header: section.header, footer: section.footer, rowIDs: rowIDs)
            )
        }

        if !duplicates.isEmpty {
            let list = duplicates.joined(separator: ", ")
            Logger.content.error("Dropped items with duplicate identifiers: \(list, privacy: .public)")
        }
    }

    var rowCount: Int {
        rows.count
    }

    func section(at index: Int) -> ResolvedSection? {
        sections.indices.contains(index) ? sections[index] : nil
    }

    /// A snapshot of this content that also reconfigures rows, and reloads sections, whose content
    /// changed since `previous`.
    func snapshot(updatingFrom previous: ResolvedContent) -> ListSnapshot {
        var snapshot = ListSnapshot()
        snapshot.appendSections(sections.map(\.id))
        for section in sections {
            snapshot.appendItems(section.rowIDs, toSection: section.id)
        }

        let previousSections = Dictionary(uniqueKeysWithValues: previous.sections.map { ($0.id, $0) })
        let reloadedSections = sections.filter { section in
            guard let old = previousSections[section.id] else { return false }
            return old.header != section.header || old.footer != section.footer
        }
        snapshot.reloadSections(reloadedSections.map(\.id))

        let reloadedRows = Set(reloadedSections.flatMap(\.rowIDs))
        let changedRows = sections.flatMap(\.rowIDs).filter { id in
            guard !reloadedRows.contains(id), let old = previous.rows[id] else { return false }
            return old.content != rows[id]?.content
        }
        snapshot.reconfigureItems(changedRows)
        return snapshot
    }

    private static func resolve(_ row: any ListRow) -> ResolvedRow {
        if let actionRow = row as? any ActionRowProtocol {
            let base = actionRow.unwrappedBase
            return ResolvedRow(id: RowID(base), row: base, actions: actionRow.unwrappedActions, content: AnyHashable(base))
        }
        return ResolvedRow(id: RowID(row), row: row, actions: RowActions(), content: AnyHashable(row))
    }
}

extension Logger {
    static let content = Logger(subsystem: "DataSourceController", category: "Content")
}
