//  Copyright © 2019 Pedro Daniel Prieto Martínez. All rights reserved.

@testable import DataSourceController
import Foundation
import Testing

@Suite("Initializers and lookups")
struct InitializerTests {
    let dataModels = DataModels()

    @Test("init(sections:) exposes the sections it was given", arguments: SectionLayout.allCases)
    func initWithSections(layout: SectionLayout) throws {
        let expected = layout.makeSections()

        let controller = DataSourceController(sections: layout.makeSections())

        #expect(controller.sectionCount == expected.count)
        #expect(controller.totalRowCount == expected.reduce(0) { $0 + $1.rows.count })
        for (index, section) in expected.enumerated() {
            #expect(controller.rowCount(for: index) == section.rows.count)
            #expect(controller.data(for: index).map(SectionTitles.init) == section.sectionData.map(SectionTitles.init))
        }
        for indexPath in expected.representativeIndexPaths {
            let product = try #require(controller.modelObject(at: indexPath) as? Product)
            #expect(product == expected[indexPath.section].rows[indexPath.row] as? Product)
        }
    }

    @Test("Out-of-bounds sections return no rows and no section data", arguments: SectionLayout.allCases)
    func outOfBoundsSection(layout: SectionLayout) {
        let controller = DataSourceController(sections: layout.makeSections())
        let sectionCount = controller.sectionCount

        for section in [-1, sectionCount, sectionCount + 1, Int.max] {
            #expect(controller.rowCount(for: section) == 0, "section \(section)")
            #expect(controller.data(for: section) == nil, "section \(section)")
            #expect(controller.modelObject(at: IndexPath(row: 0, section: section)) == nil, "section \(section)")
        }
    }

    @Test("Out-of-bounds rows return no model object", arguments: SectionLayout.allCases)
    func outOfBoundsRow(layout: SectionLayout) {
        let controller = DataSourceController(sections: layout.makeSections())

        for section in 0..<controller.sectionCount {
            let rowCount = controller.rowCount(for: section)
            for row in [-1, rowCount, rowCount + 1, Int.max] {
                #expect(controller.modelObject(at: IndexPath(row: row, section: section)) == nil, "row \(row) in section \(section)")
            }
        }
    }

    @Test("init(rows:) creates one section without section data")
    func initWithRows() {
        let controller = DataSourceController(rows: dataModels.phones)

        #expect(controller.sectionCount == 1)
        #expect(controller.productRows == [dataModels.phones])
        #expect(controller.data(for: 0) == nil)
    }

    @Test("init(section:) keeps the section's rows and data", arguments: [SectionLayout.singleSectionNoSectionData, .singleSectionWithSectionData])
    func initWithSection(layout: SectionLayout) throws {
        let section = try #require(layout.makeSections().first)

        let controller = DataSourceController(section: section)

        #expect(controller.sectionCount == 1)
        #expect(controller.productRows == [section.rows.map { $0 as? Product }])
        #expect(controller.sectionTitles == [section.sectionData.map(SectionTitles.init)])
    }

    @Test("init(row:) creates one section with one row")
    func initWithRow() throws {
        let product = try #require(dataModels.phones.first)

        let controller = DataSourceController(row: product)

        #expect(controller.sectionCount == 1)
        #expect(controller.productRows == [[product]])
    }

    @Test("An empty controller has no sections or rows")
    func emptyController() {
        let controller = DataSourceController(sections: [])

        #expect(controller.sectionCount == 0)
        #expect(controller.totalRowCount == 0)
        #expect(controller.modelObject(at: IndexPath(row: 0, section: 0)) == nil)
    }
}

@Suite("Registering cell data controllers")
struct RegistrationTests {
    let dataModels = DataModels()

    @Test("A registered model type is populated by its data controller")
    func registeredModelTypeIsPopulated() throws {
        let controller = DataSourceController(rows: dataModels.phones)
        let product = try #require(dataModels.phones.first)

        controller.register(dataController: MockCellDataController.self, for: Product.self)

        let dataController = try #require(controller.dataController(for: product) as? MockCellDataController)
        #expect(dataController.populateFunctionHasBeenCalled)
        #expect(dataController.title == product.name)
    }

    @Test("A model type with no registration has no data controller")
    func unregisteredModelTypeReturnsNil() {
        let controller = DataSourceController(rows: dataModels.phones)

        controller.register(dataController: MockCellDataController.self, for: Product.self)

        #expect(controller.dataController(for: "Not a product") == nil)
    }

    @Test("A data controller that can't handle the model returns an unpopulated controller")
    func registeredControllerThatCannotPopulate() throws {
        let names = dataModels.phones.map(\.name)
        let controller = DataSourceController(rows: names)

        // MockCellDataController only populates itself from Product and SectionDataModel.
        controller.register(dataController: MockCellDataController.self, for: String.self)

        let dataController = try #require(controller.dataController(for: names[0]) as? MockCellDataController)
        #expect(!dataController.populateFunctionHasBeenCalled)
    }

    @Test("One data controller can be registered for several model types")
    func sameControllerForSeveralTypes() throws {
        let controller = DataSourceController(rows: dataModels.phones)
        let product = try #require(dataModels.phones.first)

        controller.register(dataController: MockCellDataController.self, for: Product.self)
        controller.register(dataController: MockCellDataController.self, for: String.self)

        let productController = try #require(controller.dataController(for: product) as? MockCellDataController)
        let stringController = try #require(controller.dataController(for: "A string") as? MockCellDataController)
        #expect(productController.populateFunctionHasBeenCalled)
        #expect(!stringController.populateFunctionHasBeenCalled)
    }

    @Test("Registering again for the same model type replaces the earlier registration")
    func laterRegistrationWins() throws {
        let controller = DataSourceController(rows: dataModels.phones)
        let product = try #require(dataModels.phones.first)

        controller.register(dataController: MockCellDataController.self, for: Product.self)
        controller.register(dataController: SecondaryMockCellDataController.self, for: Product.self)

        let dataController = controller.dataController(for: product)
        #expect(!(dataController is MockCellDataController))
        let secondary = try #require(dataController as? SecondaryMockCellDataController)
        #expect(secondary.populateFunctionHasBeenCalled)
    }

    @Test("A row that is already a data controller is used as is, ignoring registrations")
    func dataControllerRowsAreUsedDirectly() throws {
        let controller = DataSourceController(rows: dataModels.phones)
        let product = try #require(dataModels.phones.first)
        let row = MockCellDataController(false)

        controller.register(dataController: MockCellDataController.self, for: Product.self)
        controller.register(dataController: SecondaryMockCellDataController.self, for: MockCellDataController.self)

        let productController = try #require(controller.dataController(for: product) as? MockCellDataController)
        let rowController = try #require(controller.dataController(for: row) as? MockCellDataController)
        #expect(productController.populateFunctionHasBeenCalled)
        #expect(!rowController.populateFunctionHasBeenCalled)
    }
}
