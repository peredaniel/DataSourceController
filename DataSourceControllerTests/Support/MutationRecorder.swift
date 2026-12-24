//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Foundation

/// A delegate notification, as `DataSourceControllerDelegate` delivers it.
enum Mutation: Equatable, CustomStringConvertible {
    case all
    case section(Int)
    case rows([IndexPath])

    /// The index paths of a `.rows` notification, sorted; `nil` for other notifications.
    var sortedIndexPaths: [IndexPath]? {
        guard case .rows(let indexPaths) = self else { return nil }
        return indexPaths.sorted()
    }

    var description: String {
        switch self {
        case .all: "all"
        case .section(let index): "section(\(index))"
        case .rows(let indexPaths): "rows(\(indexPaths.map { "[\($0.section), \($0.row)]" }.joined(separator: ", ")))"
        }
    }
}

/// Records every notification a `DataSourceController` sends to its delegate, in order.
///
/// Notifications are delivered synchronously, so tests can assert on `mutations`
/// right after calling the method under test.
final class MutationRecorder: DataSourceControllerDelegate {
    private(set) var mutations: [Mutation] = []

    func dataSourceWasMutated(_: DataSourceController) {
        mutations.append(.all)
    }

    func dataSourceWasMutated(_: DataSourceController, section: Int) {
        mutations.append(.section(section))
    }

    func dataSourceWasMutated(_: DataSourceController, rows: [IndexPath]) {
        mutations.append(.rows(rows))
    }
}

extension DataSourceController {
    /// Creates a controller for `sections` with a recorder attached as its delegate.
    ///
    /// The controller holds its delegate weakly, so callers must keep the returned recorder alive.
    static func recording(_ sections: [Section]) -> (DataSourceController, MutationRecorder) {
        let recorder = MutationRecorder()
        return (DataSourceController(sections: sections, delegate: recorder), recorder)
    }
}
