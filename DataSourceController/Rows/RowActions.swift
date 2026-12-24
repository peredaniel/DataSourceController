//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

/// The edge of a row that swipe actions are revealed from.
public enum SwipeEdge: Sendable {
    case leading
    case trailing
}

/// Closures attached to a row with modifiers like ``ListRow/onSelect(_:)``.
struct RowActions {
    var onSelect: (@MainActor () -> Void)?
    var leadingSwipeActions: (@MainActor () -> [UIContextualAction])?
    var trailingSwipeActions: (@MainActor () -> [UIContextualAction])?
    var contextMenu: (@MainActor () -> UIMenu?)?

    @MainActor
    func swipeActionsConfiguration(for edge: SwipeEdge) -> UISwipeActionsConfiguration? {
        let provider = switch edge {
        case .leading: leadingSwipeActions
        case .trailing: trailingSwipeActions
        }
        guard let actions = provider?(), !actions.isEmpty else { return nil }
        return UISwipeActionsConfiguration(actions: actions)
    }
}

/// A row with actions attached. Created by modifiers like ``ListRow/onSelect(_:)``.
///
/// Actions don't take part in the row's identity or content: an `ActionRow` has the same `id`
/// and compares equal exactly when its base row does. Adding or removing a modifier doesn't
/// delete and re-insert the row.
public struct ActionRow<Base: ListRow>: ListRow {
    public var base: Base
    var actions: RowActions

    public var id: Base.ID { base.id }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.base == rhs.base
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(base)
    }
}

public extension ListRow {
    /// Calls `action` when the user selects the row. Rows without this modifier can't be selected.
    func onSelect(_ action: @escaping @MainActor () -> Void) -> ActionRow<Self> {
        ActionRow(base: self, actions: RowActions()).onSelect(action)
    }

    /// Adds swipe actions to one edge of the row.
    ///
    /// In a ``DataSourceController``, swipe actions need the built-in list layout.
    func swipeActions(
        edge: SwipeEdge = .trailing,
        _ actions: @escaping @MainActor () -> [UIContextualAction]
    ) -> ActionRow<Self> {
        ActionRow(base: self, actions: RowActions()).swipeActions(edge: edge, actions)
    }

    /// Shows the menu that `menu` returns when the user long-presses the row.
    func contextMenu(_ menu: @escaping @MainActor () -> UIMenu?) -> ActionRow<Self> {
        ActionRow(base: self, actions: RowActions()).contextMenu(menu)
    }
}

public extension ActionRow {
    func onSelect(_ action: @escaping @MainActor () -> Void) -> Self {
        var row = self
        row.actions.onSelect = action
        return row
    }

    func swipeActions(
        edge: SwipeEdge = .trailing,
        _ actions: @escaping @MainActor () -> [UIContextualAction]
    ) -> Self {
        var row = self
        switch edge {
        case .leading: row.actions.leadingSwipeActions = actions
        case .trailing: row.actions.trailingSwipeActions = actions
        }
        return row
    }

    func contextMenu(_ menu: @escaping @MainActor () -> UIMenu?) -> Self {
        var row = self
        row.actions.contextMenu = menu
        return row
    }
}

/// Lets the content resolver unwrap an ``ActionRow`` without knowing its base type.
protocol ActionRowProtocol {
    var unwrappedBase: any ListRow { get }
    var unwrappedActions: RowActions { get }
}

extension ActionRow: ActionRowProtocol {
    var unwrappedBase: any ListRow { base }
    var unwrappedActions: RowActions { actions }
}
