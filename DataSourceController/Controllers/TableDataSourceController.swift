//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

/// Drives a `UITableView` from a declarative description of its sections and rows.
///
/// It takes the same content as ``DataSourceController``: rows that conform to
/// ``ContentConfigurationRow`` (such as ``ListItem``) or ``TableCellRow``, grouped in ``Section``s.
/// Headers and footers are shown as the table view's standard section titles.
///
/// The controller is the table view's data source and delegate. To receive other delegate
/// callbacks, such as scroll events, set ``tableViewDelegate``.
@MainActor
public final class TableDataSourceController: NSObject {
    /// The table view the controller drives.
    public let tableView: UITableView

    /// Receives the table view delegate callbacks the controller doesn't handle itself, and
    /// selection, swipe and context menu callbacks for rows without their own actions.
    public weak var tableViewDelegate: (any UITableViewDelegate)? {
        didSet {
            forwardingDelegate = tableViewDelegate
            // UIKit caches which optional methods a delegate implements when it's assigned.
            tableView.delegate = nil
            tableView.delegate = self
        }
    }

    /// A view shown in place of the list while it has no rows. Separators are hidden meanwhile.
    public var emptyView: UIView? {
        didSet {
            if let oldValue, tableView.backgroundView === oldValue {
                tableView.backgroundView = nil
            }
            updateEmptyView()
        }
    }

    /// The sections currently shown.
    public private(set) var sections: [Section] = []

    private var content = ResolvedContent()
    private var dataSource: TableDiffableDataSource?
    private var registeredRowTypes: Set<ObjectIdentifier> = []
    private var binding: ContentBinding?
    private var separatorStyleBeforeEmpty: UITableViewCell.SeparatorStyle?
    /// A copy of ``tableViewDelegate`` for the Objective-C message forwarding methods, which aren't
    /// main actor isolated. It's only written on the main actor.
    private nonisolated(unsafe) weak var forwardingDelegate: (any UITableViewDelegate)?

    /// Creates a controller together with its table view.
    public convenience init(style: UITableView.Style = .insetGrouped) {
        self.init(tableView: UITableView(frame: .zero, style: style))
    }

    /// Creates a controller for an existing table view.
    public init(tableView: UITableView) {
        self.tableView = tableView
        super.init()
        configure()
    }

    // MARK: Updating the content

    /// Shows the sections that `content` builds, animating the differences from what's shown now.
    ///
    /// Returns once the update has been applied.
    public func apply(animated: Bool = true, @SectionBuilder _ content: () -> [Section]) async {
        await apply(content(), animated: animated)
    }

    /// Shows `sections`, animating the differences from what's shown now.
    ///
    /// Returns once the update has been applied.
    public func apply(_ sections: [Section], animated: Bool = true) async {
        await withCheckedContinuation { continuation in
            update(sections, animated: animated) { continuation.resume() }
        }
    }

    /// Shows the sections that `content` builds, and updates them whenever observable state that
    /// `content` reads changes.
    ///
    /// `content` runs once now, without animation, and again after each change to an
    /// `@Observable` property it read. Calling `bind` again replaces the previous binding.
    ///
    /// The controller keeps `content` until ``unbind()`` is called or the controller is released,
    /// so capture its owner weakly or unowned to avoid a reference cycle.
    public func bind(animated: Bool = true, @SectionBuilder _ content: @escaping @MainActor () -> [Section]) {
        binding = ContentBinding(content: content) { [weak self] sections, isInitial in
            self?.update(sections, animated: animated && !isInitial)
        }
        binding?.start()
    }

    /// Stops updating the list from the content passed to ``bind(animated:_:)``.
    public func unbind() {
        binding = nil
    }

    /// The row at `indexPath`, without any actions attached to it.
    public func row(at indexPath: IndexPath) -> (any ListRow)? {
        resolvedRow(at: indexPath)?.row
    }

    func update(_ sections: [Section], animated: Bool, completion: (() -> Void)? = nil) {
        let newContent = ResolvedContent(sections)
        let snapshot = newContent.snapshot(updatingFrom: content)
        self.sections = sections
        content = newContent
        for resolved in newContent.rows.values {
            if let row = resolved.row as? any TableCellRow {
                register(row)
            }
        }
        updateEmptyView()
        dataSource?.apply(snapshot, animatingDifferences: animated, completion: completion)
    }

    // MARK: Setup

    private enum ReuseIdentifier {
        static let content = "DataSourceController.ContentCell"
        static let unsupported = "DataSourceController.UnsupportedCell"

        static func cell(for rowType: Any.Type) -> String {
            "DataSourceController.\(String(reflecting: rowType))"
        }
    }

    private func configure() {
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: ReuseIdentifier.content)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: ReuseIdentifier.unsupported)

        let dataSource = TableDiffableDataSource(tableView: tableView) { [weak self] tableView, indexPath, id in
            self?.cell(in: tableView, at: indexPath, for: id)
        }
        dataSource.sectionProvider = { [weak self] index in
            self?.content.section(at: index)
        }
        self.dataSource = dataSource
        tableView.delegate = self
    }

    private func cell(in tableView: UITableView, at indexPath: IndexPath, for id: RowID) -> UITableViewCell {
        let row = content.rows[id]?.row
        if let row = row as? any TableCellRow, let cell = dequeueCell(for: row, at: indexPath) {
            return cell
        }
        if let row = row as? any ContentConfigurationRow {
            let cell = tableView.dequeueReusableCell(withIdentifier: ReuseIdentifier.content, for: indexPath)
            cell.contentConfiguration = row.makeContentConfiguration()
            cell.accessoryType = row.accessories.first?.tableAccessoryType ?? .none
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: ReuseIdentifier.unsupported, for: indexPath)
        cell.contentConfiguration = UnsupportedRow.contentConfiguration(for: row, in: "UITableView")
        cell.backgroundColor = .systemRed
        return cell
    }

    // MARK: Cells

    private func register<Row: TableCellRow>(_: Row) {
        guard registeredRowTypes.insert(ObjectIdentifier(Row.self)).inserted else { return }
        tableView.register(Row.TableCell.self, forCellReuseIdentifier: ReuseIdentifier.cell(for: Row.self))
    }

    private func dequeueCell<Row: TableCellRow>(for row: Row, at indexPath: IndexPath) -> UITableViewCell? {
        let identifier = ReuseIdentifier.cell(for: Row.self)
        guard let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath) as? Row.TableCell
        else { return nil }
        row.configure(cell)
        return cell
    }

    private func resolvedRow(at indexPath: IndexPath) -> ResolvedRow? {
        guard let id = dataSource?.itemIdentifier(for: indexPath) else { return nil }
        return content.rows[id]
    }

    private func updateEmptyView() {
        guard let emptyView else { return }
        if tableView.backgroundView !== emptyView {
            tableView.backgroundView = emptyView
        }
        let isEmpty = content.rowCount == 0
        emptyView.isHidden = !isEmpty
        if isEmpty, separatorStyleBeforeEmpty == nil {
            separatorStyleBeforeEmpty = tableView.separatorStyle
            tableView.separatorStyle = .none
        } else if !isEmpty, let separatorStyle = separatorStyleBeforeEmpty {
            tableView.separatorStyle = separatorStyle
            separatorStyleBeforeEmpty = nil
        }
    }

    // MARK: Delegate forwarding

    override public nonisolated func responds(to selector: Selector!) -> Bool {
        super.responds(to: selector) || forwardingDelegate?.responds(to: selector) == true
    }

    override public nonisolated func forwardingTarget(for selector: Selector!) -> Any? {
        guard let forwardingDelegate, forwardingDelegate.responds(to: selector) else { return nil }
        return forwardingDelegate
    }
}

extension TableDataSourceController: UITableViewDelegate {
    public func tableView(_: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        isSelectable(at: indexPath)
    }

    public func tableView(_: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        isSelectable(at: indexPath) ? indexPath : nil
    }

    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let onSelect = resolvedRow(at: indexPath)?.actions.onSelect {
            tableView.deselectRow(at: indexPath, animated: true)
            onSelect()
        } else {
            tableViewDelegate?.tableView?(tableView, didSelectRowAt: indexPath)
        }
    }

    public func tableView(
        _ tableView: UITableView,
        leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        if let configuration = resolvedRow(at: indexPath)?.actions.swipeActionsConfiguration(for: .leading) {
            return configuration
        }
        return tableViewDelegate?.tableView?(tableView, leadingSwipeActionsConfigurationForRowAt: indexPath)
    }

    public func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        if let configuration = resolvedRow(at: indexPath)?.actions.swipeActionsConfiguration(for: .trailing) {
            return configuration
        }
        return tableViewDelegate?.tableView?(tableView, trailingSwipeActionsConfigurationForRowAt: indexPath)
    }

    public func tableView(
        _ tableView: UITableView,
        contextMenuConfigurationForRowAt indexPath: IndexPath,
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        if let makeMenu = resolvedRow(at: indexPath)?.actions.contextMenu {
            guard let menu = makeMenu() else { return nil }
            return UIContextMenuConfiguration(actionProvider: { _ in menu })
        }
        return tableViewDelegate?.tableView?(tableView, contextMenuConfigurationForRowAt: indexPath, point: point)
    }

    private func isSelectable(at indexPath: IndexPath) -> Bool {
        if resolvedRow(at: indexPath)?.actions.onSelect != nil { return true }
        let didSelect = #selector(UITableViewDelegate.tableView(_:didSelectRowAt:))
        return tableViewDelegate?.responds(to: didSelect) ?? false
    }
}

/// Adds section titles, which `UITableViewDiffableDataSource` only provides through subclassing.
private final class TableDiffableDataSource: UITableViewDiffableDataSource<SectionID, RowID> {
    var sectionProvider: ((Int) -> ResolvedSection?)?

    override func tableView(_: UITableView, titleForHeaderInSection section: Int) -> String? {
        sectionProvider?(section)?.header
    }

    override func tableView(_: UITableView, titleForFooterInSection section: Int) -> String? {
        sectionProvider?(section)?.footer
    }
}
