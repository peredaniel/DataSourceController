//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Foundation
import Testing

/// These tests document the 1.x behavior of `RowManager`, including its quirks,
/// so the 2.0 rewrite can be checked against it.
@Suite("Row manager")
struct RowManagerTests {
    let dataModels = DataModels()
    let newRow = "This is a new object"

    // MARK: - add(row:at:)

    @Test("Adding a row at a valid index path inserts it there", arguments: SectionLayout.allCases)
    func addRowAtValidIndexPath(layout: SectionLayout) {
        for indexPath in layout.makeSections().representativeIndexPaths {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expected = layout.makeSections().testRows
            expected[indexPath.section].insert(.string(newRow), at: indexPath.row)

            controller.add(row: newRow, at: indexPath)

            #expect(controller.testRows == expected, "at \(indexPath)")
            #expect(recorder.mutations == [.section(indexPath.section)], "at \(indexPath)")
        }
    }

    @Test("Adding a row past the end of a section appends it to that section", arguments: SectionLayout.allCases)
    func addRowPastEndOfSection(layout: SectionLayout) {
        for section in layout.makeSections().indices {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expected = layout.makeSections().testRows
            expected[section].append(.string(newRow))

            controller.add(row: newRow, at: IndexPath(row: expected[section].count + 10, section: section))

            #expect(controller.testRows == expected, "section \(section)")
            #expect(recorder.mutations == [.section(section)], "section \(section)")
        }
    }

    /// 1.x quirk: a negative row is out of bounds, so the row is appended rather than rejected.
    @Test("Adding a row at a negative row appends it to that section")
    func addRowAtNegativeRow() {
        let (controller, recorder) = DataSourceController.recording(SectionLayout.multipleSectionsNoSectionData.makeSections())
        var expected = SectionLayout.multipleSectionsNoSectionData.makeSections().testRows
        expected[1].append(.string(newRow))

        controller.add(row: newRow, at: IndexPath(row: -1, section: 1))

        #expect(controller.testRows == expected)
        #expect(recorder.mutations == [.section(1)])
    }

    @Test("Adding a row to an out-of-bounds section appends a new section with that row", arguments: SectionLayout.allCases)
    func addRowToOutOfBoundsSection(layout: SectionLayout) {
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())
        let expected = layout.makeSections().testRows + [[.string(newRow)]]

        controller.add(row: newRow, at: IndexPath(row: 10, section: expected.count + 5))

        #expect(controller.testRows == expected)
        #expect(controller.data(for: expected.count - 1) == nil)
        #expect(recorder.mutations == [.all])
    }

    // MARK: - update(row:at:)

    @Test("Updating a row at a valid index path replaces it", arguments: SectionLayout.allCases)
    func updateRowAtValidIndexPath(layout: SectionLayout) {
        for indexPath in layout.makeSections().representativeIndexPaths {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expected = layout.makeSections().testRows
            expected[indexPath.section][indexPath.row] = .string(newRow)

            controller.update(row: newRow, at: indexPath)

            #expect(controller.testRows == expected, "at \(indexPath)")
            #expect(recorder.mutations == [.rows([indexPath])], "at \(indexPath)")
        }
    }

    @Test("Updating a row at an out-of-bounds index path changes nothing", arguments: SectionLayout.allCases)
    func updateRowOutOfBounds(layout: SectionLayout) {
        let sections = layout.makeSections()
        let outOfBounds = [IndexPath(row: 0, section: sections.count), IndexPath(row: 0, section: -1)]
            + sections.indices.flatMap { [IndexPath(row: sections[$0].rows.count, section: $0), IndexPath(row: -1, section: $0)] }

        for indexPath in outOfBounds {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())

            controller.update(row: newRow, at: indexPath)

            #expect(controller.testRows == layout.makeSections().testRows, "at \(indexPath)")
            #expect(recorder.mutations.isEmpty, "at \(indexPath)")
        }
    }

    // MARK: - update(rows:atSection:)

    @Test("Replacing the rows of a valid section keeps its section data", arguments: SectionLayout.allCases)
    func replaceRowsInValidSection(layout: SectionLayout) {
        for section in layout.makeSections().indices {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expected = layout.makeSections().testRows
            expected[section] = dataModels.pads.map(TestRow.product)

            controller.update(rows: dataModels.pads, atSection: section)

            #expect(controller.testRows == expected, "section \(section)")
            #expect(controller.sectionTitles == layout.makeSections().sectionTitles, "section \(section)")
            // 1.x quirk: the notification lists the new rows' index paths, whatever the old row count was.
            let newIndexPaths = dataModels.pads.indices.map { IndexPath(row: $0, section: section) }
            #expect(recorder.mutations == [.rows(newIndexPaths)], "section \(section)")
        }
    }

    @Test("Replacing the rows of an out-of-bounds section changes nothing", arguments: [-1, 4, 5, Int.max])
    func replaceRowsInOutOfBoundsSection(section: Int) {
        let layout = SectionLayout.multipleSectionsNoSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.update(rows: dataModels.pads, atSection: section)

        #expect(controller.testRows == layout.makeSections().testRows)
        #expect(recorder.mutations.isEmpty)
    }

    // MARK: - update(rows: [IndexPath: Any])

    @Test("Updating rows by index path replaces each of them", arguments: SectionLayout.allCases)
    func updateRowsAtValidIndexPaths(layout: SectionLayout) {
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())
        let indexPaths = layout.makeSections().representativeIndexPaths
        let newRows = Dictionary(uniqueKeysWithValues: indexPaths.map { ($0, "New row at \($0)") })
        var expected = layout.makeSections().testRows
        for (indexPath, row) in newRows {
            expected[indexPath.section][indexPath.row] = .string(row)
        }

        controller.update(rows: newRows)

        #expect(controller.testRows == expected)
        #expect(controller.sectionTitles == layout.makeSections().sectionTitles)
        #expect(recorder.mutations.count == 1)
        #expect(recorder.mutations.first?.sortedIndexPaths == indexPaths.sorted())
    }

    @Test("Updating rows with an empty dictionary changes nothing but still notifies")
    func updateRowsWithEmptyDictionary() {
        let layout = SectionLayout.multipleSectionsWithSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.update(rows: [:])

        #expect(controller.testRows == layout.makeSections().testRows)
        #expect(recorder.mutations == [.rows([])])
    }

    /// 1.x quirk: a single key in an out-of-bounds section discards the whole update.
    @Test("Updating rows with any out-of-bounds section changes nothing")
    func updateRowsWithOutOfBoundsSection() {
        let layout = SectionLayout.multipleSectionsWithSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())
        var newRows = Dictionary(uniqueKeysWithValues: layout.makeSections().representativeIndexPaths.map { ($0, "New row at \($0)") })
        newRows[IndexPath(row: 0, section: 5)] = "Invalid row"

        controller.update(rows: newRows)

        #expect(controller.testRows == layout.makeSections().testRows)
        #expect(recorder.mutations.isEmpty)
    }

    @Test("Updating rows skips out-of-bounds rows and applies the rest")
    func updateRowsWithOutOfBoundsRows() {
        let layout = SectionLayout.multipleSectionsWithSectionData
        let sections = layout.makeSections()
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())
        let validRows = Dictionary(uniqueKeysWithValues: sections.representativeIndexPaths.map { ($0, "New row at \($0)") })
        let invalidRows = Dictionary(uniqueKeysWithValues: sections.indices.map { section in
            let indexPath = IndexPath(row: sections[section].rows.count + section, section: section)
            return (indexPath, "Invalid row at \(indexPath)")
        })
        var expected = sections.testRows
        for (indexPath, row) in validRows {
            expected[indexPath.section][indexPath.row] = .string(row)
        }

        controller.update(rows: validRows.merging(invalidRows) { _, new in new })

        #expect(controller.testRows == expected)
        #expect(controller.sectionTitles == layout.makeSections().sectionTitles)
        #expect(recorder.mutations.count == 1)
        #expect(recorder.mutations.first?.sortedIndexPaths == validRows.keys.sorted())
    }

    // MARK: - remove(rowAt:)

    @Test("Removing a row at a valid index path removes only that row", arguments: SectionLayout.allCases)
    func removeRowAtValidIndexPath(layout: SectionLayout) {
        for indexPath in layout.makeSections().representativeIndexPaths {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expected = layout.makeSections().testRows
            expected[indexPath.section].remove(at: indexPath.row)

            controller.remove(rowAt: indexPath)

            #expect(controller.testRows == expected, "at \(indexPath)")
            #expect(controller.sectionTitles == layout.makeSections().sectionTitles, "at \(indexPath)")
            #expect(recorder.mutations == [.all], "at \(indexPath)")
        }
    }

    @Test("Removing the last row of a section removes the section")
    func removeLastRowRemovesSection() {
        let sections = SectionLayout.multipleSectionsWithSectionData.makeSections()
        let (controller, recorder) = DataSourceController.recording(sections + [Section(rows: [newRow])])

        controller.remove(rowAt: IndexPath(row: 0, section: sections.count))

        #expect(controller.testRows == SectionLayout.multipleSectionsWithSectionData.makeSections().testRows)
        #expect(recorder.mutations == [.all])
    }

    @Test("Removing a row at an out-of-bounds index path changes nothing", arguments: SectionLayout.allCases)
    func removeRowOutOfBounds(layout: SectionLayout) {
        let sections = layout.makeSections()
        let outOfBounds = [IndexPath(row: 0, section: sections.count), IndexPath(row: 0, section: -1)]
            + sections.indices.flatMap { [IndexPath(row: sections[$0].rows.count + 10, section: $0), IndexPath(row: -1, section: $0)] }

        for indexPath in outOfBounds {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())

            controller.remove(rowAt: indexPath)

            #expect(controller.testRows == layout.makeSections().testRows, "at \(indexPath)")
            #expect(recorder.mutations.isEmpty, "at \(indexPath)")
        }
    }

    // MARK: - notify: false

    enum RowOperation: CaseIterable, CustomTestStringConvertible {
        case add, update, replaceSectionRows, updateByIndexPath, remove

        var testDescription: String {
            switch self {
            case .add: "add(row:at:)"
            case .update: "update(row:at:)"
            case .replaceSectionRows: "update(rows:atSection:)"
            case .updateByIndexPath: "update(rows:)"
            case .remove: "remove(rowAt:)"
            }
        }

        func perform(on controller: DataSourceController) {
            let indexPath = IndexPath(row: 0, section: 0)
            switch self {
            case .add: controller.add(row: "Row", at: indexPath, notify: false)
            case .update: controller.update(row: "Row", at: indexPath, notify: false)
            case .replaceSectionRows: controller.update(rows: ["Row"], atSection: 0, notify: false)
            case .updateByIndexPath: controller.update(rows: [indexPath: "Row"], notify: false)
            case .remove: controller.remove(rowAt: indexPath, notify: false)
            }
        }
    }

    @Test("With notify: false, row changes are applied without notifying the delegate", arguments: RowOperation.allCases)
    func rowChangesWithoutNotifying(operation: RowOperation) {
        let layout = SectionLayout.multipleSectionsNoSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        operation.perform(on: controller)

        #expect(controller.testRows != layout.makeSections().testRows)
        #expect(recorder.mutations.isEmpty)
    }
}
