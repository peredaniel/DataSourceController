//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

/// A group of rows with an optional header and footer.
///
/// ```swift
/// Section("Favorites", footer: "Swipe to remove") {
///     ForEach(favorites) { ListItem(id: $0.id, text: $0.name) }
/// }
/// ```
///
/// A section's identity decides how it animates across updates. Pass an `id` when sections can be
/// inserted, removed or reordered. Without one, a section is identified by its position, which is
/// right for lists whose set of sections doesn't change.
public struct Section {
    enum Identity {
        case explicit(SectionID)
        case positional
    }

    let identity: Identity
    public var header: String?
    public var footer: String?
    public var rows: [any ListRow]

    /// Creates a section with an explicit identity.
    public init(
        id: some Hashable & Sendable,
        header: String? = nil,
        footer: String? = nil,
        @RowBuilder rows: () -> [any ListRow]
    ) {
        identity = .explicit(SectionID(id))
        self.header = header
        self.footer = footer
        self.rows = rows()
    }

    /// Creates a section identified by its position in the list.
    public init(
        _ header: String? = nil,
        footer: String? = nil,
        @RowBuilder rows: () -> [any ListRow]
    ) {
        identity = .positional
        self.header = header
        self.footer = footer
        self.rows = rows()
    }
}

/// Builds one row, or one section, for each element of a sequence.
///
/// Inside a ``Section``, the closure returns rows; at the top level of a list, it returns sections.
public struct ForEach<Data: Sequence, Content> {
    let content: [Content]
}

public extension ForEach where Content == any ListRow {
    init(_ data: Data, @RowBuilder rows: (Data.Element) -> [any ListRow]) {
        content = data.flatMap(rows)
    }
}

public extension ForEach where Content == Section {
    init(_ data: Data, @SectionBuilder sections: (Data.Element) -> [Section]) {
        content = data.flatMap(sections)
    }
}

/// Another name for ``Section``, for files that also import SwiftUI.
///
/// SwiftUI has a `Section` too. In a file that imports both modules, building sections works as
/// usual, because the context picks the right type, but naming the type, as in `[Section]`, is
/// ambiguous. The module's name can't tell them apart either: `DataSourceController.Section`
/// refers to a member of the ``DataSourceController/DataSourceController`` class. Name the type
/// `ListSection` instead:
///
/// ```swift
/// @SectionBuilder private var content: [ListSection] {
///     ListSection("Players") {
///         ListForEach(players) { ScoreRow(player: $0) }
///     }
/// }
/// ```
public typealias ListSection = Section

/// Another name for ``ForEach``, for files that also import SwiftUI.
///
/// See ``ListSection`` for why the alias exists.
public typealias ListForEach<Data: Sequence, Content> = ForEach<Data, Content>
