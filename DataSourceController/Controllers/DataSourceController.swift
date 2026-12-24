//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import UIKit

/// Drives a `UICollectionView` from a declarative description of its sections and rows.
///
/// ```swift
/// let list = DataSourceController(layout: .list(appearance: .insetGrouped))
///
/// list.bind { [model] in
///     Section("Devices") {
///         ForEach(model.devices) { device in
///             ListItem(id: device.id, text: device.name, accessories: [.disclosureIndicator])
///                 .onSelect { model.select(device) }
///         }
///     }
///     if model.showsArchived {
///         Section(id: "archived", header: "Archived") { /* ... */ }
///     }
/// }
/// ```
///
/// Every update is applied as a diffable data source snapshot. Rows keep their identity through
/// their `id`, so changes animate as insertions, deletions and moves, and rows whose content
/// changed are reconfigured in place.
///
/// The controller is the collection view's data source and delegate. To receive other delegate
/// callbacks, such as scroll events, set ``collectionViewDelegate``.
@MainActor
public final class DataSourceController: NSObject {
    /// The layout of the collection view the controller creates.
    public enum Layout {
        /// A table-style list. Sections show their header and footer, and rows support swipe
        /// actions.
        case list(appearance: UICollectionLayoutListConfiguration.Appearance = .insetGrouped)
        /// Any other layout. Headers and footers use the standard section header and footer
        /// element kinds; swipe actions aren't available.
        case custom(UICollectionViewLayout)
    }

    /// The collection view the controller drives.
    public let collectionView: UICollectionView

    /// Receives the collection view delegate callbacks the controller doesn't handle itself, and
    /// selection and context menu callbacks for rows without their own actions.
    public weak var collectionViewDelegate: (any UICollectionViewDelegate)? {
        didSet {
            forwardingDelegate = collectionViewDelegate
            // UIKit caches which optional methods a delegate implements when it's assigned.
            collectionView.delegate = nil
            collectionView.delegate = self
        }
    }

    /// A view shown in place of the list while it has no rows.
    public var emptyView: UIView? {
        didSet {
            if let oldValue, collectionView.backgroundView === oldValue {
                collectionView.backgroundView = nil
            }
            updateEmptyView()
        }
    }

    /// The sections currently shown.
    public private(set) var sections: [Section] = []

    private let appearance: UICollectionLayoutListConfiguration.Appearance?
    private var content = ResolvedContent()
    private var dataSource: UICollectionViewDiffableDataSource<SectionID, RowID>?
    private var registrations: [ObjectIdentifier: Any] = [:]
    private var binding: ContentBinding?
    /// A copy of ``collectionViewDelegate`` for the Objective-C message forwarding methods, which
    /// aren't main actor isolated. It's only written on the main actor.
    private nonisolated(unsafe) weak var forwardingDelegate: (any UICollectionViewDelegate)?

    /// Creates a controller together with its collection view.
    public init(layout: Layout = .list()) {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
        switch layout {
        case .list(let appearance):
            self.appearance = appearance
        case .custom:
            appearance = nil
        }
        super.init()

        switch layout {
        case .list(let appearance):
            collectionView.collectionViewLayout = makeListLayout(appearance: appearance)
            // The list layout's own background is cleared (see `makeListLayout`), so the collection
            // view shows the same color instead.
            collectionView.backgroundColor = appearance == .plain ? .systemBackground : .systemGroupedBackground
        case .custom(let customLayout):
            collectionView.collectionViewLayout = customLayout
        }
        configure()
    }

    /// Creates a controller for an existing collection view, keeping its layout.
    public init(collectionView: UICollectionView) {
        self.collectionView = collectionView
        appearance = nil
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
            if let row = resolved.row as? any CollectionCellRow {
                prepareRegistration(for: row)
            }
        }
        updateEmptyView()
        dataSource?.apply(snapshot, animatingDifferences: animated, completion: completion)
    }

    // MARK: Setup

    private func configure() {
        let contentRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, RowID> { [weak self] cell, _, id in
            guard let row = self?.content.rows[id]?.row as? any ContentConfigurationRow else { return }
            cell.contentConfiguration = row.makeContentConfiguration()
            cell.accessories = row.accessories.map(\.cellAccessory)
        }
        let unsupportedRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, RowID> { [weak self] cell, _, id in
            cell.contentConfiguration = UnsupportedRow.contentConfiguration(
                for: self?.content.rows[id]?.row,
                in: "UICollectionView"
            )
            var background = cell.defaultBackgroundConfiguration()
            background.backgroundColor = .systemRed
            cell.backgroundConfiguration = background
            cell.accessories = []
        }

        let dataSource = UICollectionViewDiffableDataSource<SectionID, RowID>(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, id in
            let row = self?.content.rows[id]?.row
            if let row = row as? any CollectionCellRow, let cell = self?.dequeueCell(for: row, at: indexPath) {
                return cell
            }
            let registration = row is any ContentConfigurationRow ? contentRegistration : unsupportedRegistration
            return collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: id)
        }

        let header = makeSupplementaryRegistration(kind: UICollectionView.elementKindSectionHeader)
        let footer = makeSupplementaryRegistration(kind: UICollectionView.elementKindSectionFooter)
        dataSource.supplementaryViewProvider = { collectionView, kind, indexPath in
            switch kind {
            case UICollectionView.elementKindSectionHeader:
                collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
            case UICollectionView.elementKindSectionFooter:
                collectionView.dequeueConfiguredReusableSupplementary(using: footer, for: indexPath)
            default:
                nil
            }
        }

        self.dataSource = dataSource
        collectionView.delegate = self
    }

    private func makeListLayout(appearance: UICollectionLayoutListConfiguration.Appearance) -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] sectionIndex, environment in
            var configuration = UICollectionLayoutListConfiguration(appearance: appearance)
            // The list layout paints its background with a decoration view that covers the
            // collection view's `backgroundView`, which would hide `emptyView`.
            configuration.backgroundColor = .clear
            let section = self?.content.section(at: sectionIndex)
            configuration.headerMode = section?.header == nil ? .none : .supplementary
            configuration.footerMode = section?.footer == nil ? .none : .supplementary
            configuration.leadingSwipeActionsConfigurationProvider = { [weak self] indexPath in
                self?.resolvedRow(at: indexPath)?.actions.swipeActionsConfiguration(for: .leading)
            }
            configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
                self?.resolvedRow(at: indexPath)?.actions.swipeActionsConfiguration(for: .trailing)
            }
            return NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
        }
    }

    private func makeSupplementaryRegistration(
        kind: String
    ) -> UICollectionView.SupplementaryRegistration<UICollectionViewListCell> {
        let isHeader = kind == UICollectionView.elementKindSectionHeader
        let isPlain = appearance == .plain
        return UICollectionView.SupplementaryRegistration(elementKind: kind) { [weak self] view, _, indexPath in
            let section = self?.content.section(at: indexPath.section)
            var configuration = switch (isHeader, isPlain) {
            case (true, true): UIListContentConfiguration.plainHeader()
            case (true, false): UIListContentConfiguration.groupedHeader()
            case (false, true): UIListContentConfiguration.plainFooter()
            case (false, false): UIListContentConfiguration.groupedFooter()
            }
            configuration.text = isHeader ? section?.header : section?.footer
            view.contentConfiguration = configuration
        }
    }

    // MARK: Cells

    private func prepareRegistration<Row: CollectionCellRow>(for _: Row) {
        let key = ObjectIdentifier(Row.self)
        guard registrations[key] == nil else { return }
        registrations[key] = UICollectionView.CellRegistration<Row.CollectionCell, Row> { cell, _, row in
            row.configure(cell)
        }
    }

    private func dequeueCell<Row: CollectionCellRow>(for row: Row, at indexPath: IndexPath) -> UICollectionViewCell? {
        guard let registration = registrations[ObjectIdentifier(Row.self)]
            as? UICollectionView.CellRegistration<Row.CollectionCell, Row>
        else { return nil }
        return collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: row)
    }

    private func resolvedRow(at indexPath: IndexPath) -> ResolvedRow? {
        guard let id = dataSource?.itemIdentifier(for: indexPath) else { return nil }
        return content.rows[id]
    }

    private func updateEmptyView() {
        guard let emptyView else { return }
        if collectionView.backgroundView !== emptyView {
            collectionView.backgroundView = emptyView
        }
        emptyView.isHidden = content.rowCount > 0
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

extension DataSourceController: UICollectionViewDelegate {
    public func collectionView(_: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        isSelectable(at: indexPath)
    }

    public func collectionView(_: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        isSelectable(at: indexPath)
    }

    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let onSelect = resolvedRow(at: indexPath)?.actions.onSelect {
            collectionView.deselectItem(at: indexPath, animated: true)
            onSelect()
        } else {
            collectionViewDelegate?.collectionView?(collectionView, didSelectItemAt: indexPath)
        }
    }

    public func collectionView(
        _ collectionView: UICollectionView,
        contextMenuConfigurationForItemsAt indexPaths: [IndexPath],
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        if indexPaths.count == 1, let indexPath = indexPaths.first,
           let makeMenu = resolvedRow(at: indexPath)?.actions.contextMenu
        {
            guard let menu = makeMenu() else { return nil }
            return UIContextMenuConfiguration(actionProvider: { _ in menu })
        }
        return collectionViewDelegate?.collectionView?(
            collectionView,
            contextMenuConfigurationForItemsAt: indexPaths,
            point: point
        )
    }

    private func isSelectable(at indexPath: IndexPath) -> Bool {
        if resolvedRow(at: indexPath)?.actions.onSelect != nil { return true }
        let didSelect = #selector(UICollectionViewDelegate.collectionView(_:didSelectItemAt:))
        return collectionViewDelegate?.responds(to: didSelect) ?? false
    }
}
