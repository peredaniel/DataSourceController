//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Foundation
import Testing

/// What 1.x covered with its row and section manager tests: every kind of change to the content
/// ends up on screen, for every layout and both controllers.
@MainActor
@Suite("Updating content")
struct ContentUpdateTests {
    @Test("Shows every section, row, header and footer", arguments: ListCase.all)
    func initialContent(listCase: ListCase) async {
        let harness = listCase.kind.makeHarness()
        let groups = listCase.layout.makeGroups()

        await harness.show(groups.sections, animated: false)

        #expect(harness.displayedSections() == groups.expectedDisplay)
    }

    @Test("An edit to the model is shown after an animated update", arguments: ListCase.all, Edit.allCases)
    func edit(listCase: ListCase, edit: Edit) async {
        let harness = listCase.kind.makeHarness()
        var groups = listCase.layout.makeGroups()
        await harness.show(groups.sections, animated: false)

        edit.apply(to: &groups)
        await harness.show(groups.sections, animated: true)

        #expect(harness.displayedSections() == groups.expectedDisplay)
    }

    @Test("Several edits in a row end up showing the last content", arguments: ControllerKind.allCases)
    func consecutiveEdits(kind: ControllerKind) async {
        let harness = kind.makeHarness()
        var groups = ListLayout.multipleSectionsMixingHeaders.makeGroups()
        await harness.show(groups.sections, animated: false)

        let edits: [Edit] = [
            .insertRowAtStart, .moveRowAcrossSections, .renameMiddleRow, .insertSectionAtStart,
            .changeFirstHeader, .removeLastRow, .moveLastSectionToFront, .appendRowToLastSection,
            .removeFirstSection, .moveRowWithinSection, .removeAllHeadersAndFooters, .removeFirstRow
        ]
        for edit in edits {
            edit.apply(to: &groups)
            await harness.apply(groups.sections, animated: true)
        }
        layOut(harness.view)

        #expect(harness.displayedSections() == groups.expectedDisplay)
    }

    @Test("row(at:) returns the row at every valid index path", arguments: ListCase.all)
    func lookups(listCase: ListCase) async {
        let harness = listCase.kind.makeHarness()
        let groups = listCase.layout.makeGroups()
        await harness.show(groups.sections, animated: false)

        for (section, group) in groups.enumerated() {
            for (row, device) in group.devices.enumerated() {
                let found = harness.row(at: IndexPath(row: row, section: section)) as? ListItem<Int>
                #expect(found?.id == device.id)
            }
        }
    }

    @Test("Out-of-bounds index paths have no row", arguments: ListCase.all)
    func outOfBoundsLookups(listCase: ListCase) async {
        let harness = listCase.kind.makeHarness()
        let groups = listCase.layout.makeGroups()
        await harness.show(groups.sections, animated: false)

        let rowCount = groups[0].devices.count
        let sections = [-1, groups.count, groups.count + 1, Int.max].map { IndexPath(row: 0, section: $0) }
        let rows = [-1, rowCount, rowCount + 1, Int.max].map { IndexPath(row: $0, section: 0) }
        let indexPaths = sections + rows
        for indexPath in indexPaths {
            #expect(harness.row(at: indexPath) == nil, "\(indexPath)")
        }
    }

    @Test("An empty list has no sections or rows", arguments: ControllerKind.allCases)
    func emptyList(kind: ControllerKind) async {
        let harness = kind.makeHarness()
        await harness.show([], animated: false)

        #expect(harness.displayedSections().isEmpty)
        #expect(harness.row(at: [0, 0]) == nil)
    }
}
