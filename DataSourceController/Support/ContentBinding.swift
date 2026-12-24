//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import Observation

/// Re-evaluates a list's content whenever observable state it read changes.
///
/// Each evaluation runs inside `withObservationTracking`. Its change handler fires once, at the
/// first change to any property read during the evaluation. Re-evaluation happens in a new main
/// actor task, after the code making the change has finished, so a burst of changes made in one go
/// produces a single update.
@MainActor
final class ContentBinding {
    private let content: @MainActor () -> [Section]
    private let update: @MainActor (_ sections: [Section], _ isInitial: Bool) -> Void

    init(
        content: @escaping @MainActor () -> [Section],
        update: @escaping @MainActor (_ sections: [Section], _ isInitial: Bool) -> Void
    ) {
        self.content = content
        self.update = update
    }

    func start() {
        evaluate(isInitial: true)
    }

    private func evaluate(isInitial: Bool) {
        let sections = withObservationTracking {
            content()
        } onChange: { [weak self] in
            Task { @MainActor in self?.evaluate(isInitial: false) }
        }
        update(sections, isInitial)
    }
}
