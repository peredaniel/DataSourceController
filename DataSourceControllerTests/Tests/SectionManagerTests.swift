//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Foundation
import Testing

/// These tests document the 1.x behavior of `SectionManager`, so the 2.0 rewrite can be checked against it.
@Suite("Section manager")
struct SectionManagerTests {
    let dataModels = DataModels()
    let newTitles = SectionTitles(header: "New header", footer: "New footer")

    func makeNewSection() -> Section {
        Section(sectionData: SectionDataModel(header: newTitles.header, footer: newTitles.footer), rows: dataModels.pads)
    }

    var newSectionRows: [TestRow] {
        dataModels.pads.map(TestRow.product)
    }

    // MARK: - add(section:at:)

    @Test("Adding a section at a valid index inserts it there", arguments: SectionLayout.allCases)
    func addSectionAtValidIndex(layout: SectionLayout) {
        for index in layout.makeSections().indices {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expectedRows = layout.makeSections().testRows
            var expectedTitles = layout.makeSections().sectionTitles
            expectedRows.insert(newSectionRows, at: index)
            expectedTitles.insert(newTitles, at: index)

            controller.add(section: makeNewSection(), at: index)

            #expect(controller.testRows == expectedRows, "at \(index)")
            #expect(controller.sectionTitles == expectedTitles, "at \(index)")
            #expect(recorder.mutations == [.all], "at \(index)")
        }
    }

    @Test("Adding a section with no index or an out-of-bounds index appends it", arguments: [Int?.none, -1, 4, 5, Int.max])
    func addSectionAppends(index: Int?) {
        let layout = SectionLayout.multipleSectionsWithSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.add(section: makeNewSection(), at: index)

        #expect(controller.testRows == layout.makeSections().testRows + [newSectionRows])
        #expect(controller.sectionTitles == layout.makeSections().sectionTitles + [newTitles])
        #expect(recorder.mutations == [.all])
    }

    // MARK: - update(section:at:)

    @Test("Updating a section at a valid index replaces it", arguments: SectionLayout.allCases)
    func updateSectionAtValidIndex(layout: SectionLayout) {
        for index in layout.makeSections().indices {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expectedRows = layout.makeSections().testRows
            var expectedTitles = layout.makeSections().sectionTitles
            expectedRows[index] = newSectionRows
            expectedTitles[index] = newTitles

            controller.update(section: makeNewSection(), at: index)

            #expect(controller.testRows == expectedRows, "at \(index)")
            #expect(controller.sectionTitles == expectedTitles, "at \(index)")
            #expect(recorder.mutations == [.section(index)], "at \(index)")
        }
    }

    @Test("Updating a section at an out-of-bounds index changes nothing", arguments: [-1, 1, 2, Int.max])
    func updateSectionOutOfBounds(index: Int) {
        let layout = SectionLayout.singleSectionWithSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.update(section: makeNewSection(), at: index)

        #expect(controller.testRows == layout.makeSections().testRows)
        #expect(controller.sectionTitles == layout.makeSections().sectionTitles)
        #expect(recorder.mutations.isEmpty)
    }

    // MARK: - update(sectionData:at:)

    @Test("Updating section data at a valid index keeps the section's rows", arguments: SectionLayout.allCases)
    func updateSectionDataAtValidIndex(layout: SectionLayout) {
        for index in layout.makeSections().indices {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expectedTitles = layout.makeSections().sectionTitles
            expectedTitles[index] = newTitles

            controller.update(sectionData: SectionDataModel(header: newTitles.header, footer: newTitles.footer), at: index)

            #expect(controller.testRows == layout.makeSections().testRows, "at \(index)")
            #expect(controller.sectionTitles == expectedTitles, "at \(index)")
            #expect(recorder.mutations == [.section(index)], "at \(index)")
        }
    }

    @Test("Updating section data at an out-of-bounds index changes nothing", arguments: [-1, 4, 5, Int.max])
    func updateSectionDataOutOfBounds(index: Int) {
        let layout = SectionLayout.multipleSectionsNoSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.update(sectionData: SectionDataModel(header: newTitles.header, footer: newTitles.footer), at: index)

        #expect(controller.sectionTitles == layout.makeSections().sectionTitles)
        #expect(recorder.mutations.isEmpty)
    }

    // MARK: - update(allSections:)

    @Test("Replacing all sections swaps in the new ones", arguments: SectionLayout.allCases)
    func replaceAllSections(layout: SectionLayout) {
        let (controller, recorder) = DataSourceController.recording(SectionLayout.multipleSectionsWithSectionData.makeSections())

        controller.update(allSections: layout.makeSections())

        #expect(controller.testRows == layout.makeSections().testRows)
        #expect(controller.sectionTitles == layout.makeSections().sectionTitles)
        #expect(recorder.mutations == [.all])
    }

    @Test("Replacing all sections with none empties the controller")
    func replaceAllSectionsWithNone() {
        let (controller, recorder) = DataSourceController.recording(SectionLayout.multipleSectionsWithSectionData.makeSections())

        controller.update(allSections: [])

        #expect(controller.sectionCount == 0)
        #expect(recorder.mutations == [.all])
    }

    // MARK: - remove(sectionAt:)

    @Test("Removing a section at a valid index removes only that section", arguments: SectionLayout.allCases)
    func removeSectionAtValidIndex(layout: SectionLayout) {
        for index in layout.makeSections().indices {
            let (controller, recorder) = DataSourceController.recording(layout.makeSections())
            var expectedRows = layout.makeSections().testRows
            var expectedTitles = layout.makeSections().sectionTitles
            expectedRows.remove(at: index)
            expectedTitles.remove(at: index)

            controller.remove(sectionAt: index)

            #expect(controller.testRows == expectedRows, "at \(index)")
            #expect(controller.sectionTitles == expectedTitles, "at \(index)")
            #expect(recorder.mutations == [.all], "at \(index)")
        }
    }

    @Test("Removing a section at an out-of-bounds index changes nothing", arguments: [-1, 4, 5, Int.max])
    func removeSectionOutOfBounds(index: Int) {
        let layout = SectionLayout.multipleSectionsWithSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.remove(sectionAt: index)

        #expect(controller.testRows == layout.makeSections().testRows)
        #expect(recorder.mutations.isEmpty)
    }

    // MARK: - removeAllSections(notify:)

    @Test("Removing all sections empties the controller", arguments: SectionLayout.allCases)
    func removeAllSections(layout: SectionLayout) {
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        controller.removeAllSections(notify: true)

        #expect(controller.sectionCount == 0)
        #expect(controller.totalRowCount == 0)
        #expect(recorder.mutations == [.all])
    }

    // MARK: - notify: false

    enum SectionOperation: CaseIterable, CustomTestStringConvertible {
        case add, update, updateSectionData, replaceAll, remove, removeAll

        var testDescription: String {
            switch self {
            case .add: "add(section:at:)"
            case .update: "update(section:at:)"
            case .updateSectionData: "update(sectionData:at:)"
            case .replaceAll: "update(allSections:)"
            case .remove: "remove(sectionAt:)"
            case .removeAll: "removeAllSections(notify:)"
            }
        }

        func perform(on controller: DataSourceController) {
            let section = Section(sectionData: SectionDataModel(header: "Header"), rows: ["Row"])
            switch self {
            case .add: controller.add(section: section, at: 0, notify: false)
            case .update: controller.update(section: section, at: 0, notify: false)
            case .updateSectionData: controller.update(sectionData: SectionDataModel(header: "New header"), at: 0, notify: false)
            case .replaceAll: controller.update(allSections: [section], notify: false)
            case .remove: controller.remove(sectionAt: 0, notify: false)
            case .removeAll: controller.removeAllSections(notify: false)
            }
        }
    }

    @Test("With notify: false, section changes are applied without notifying the delegate", arguments: SectionOperation.allCases)
    func sectionChangesWithoutNotifying(operation: SectionOperation) {
        let layout = SectionLayout.multipleSectionsNoSectionData
        let (controller, recorder) = DataSourceController.recording(layout.makeSections())

        operation.perform(on: controller)

        let unchanged = controller.testRows == layout.makeSections().testRows
            && controller.sectionTitles == layout.makeSections().sectionTitles
        #expect(!unchanged)
        #expect(recorder.mutations.isEmpty)
    }
}
