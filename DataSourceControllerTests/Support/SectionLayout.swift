//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Foundation
import Testing

/// The section layouts the tests exercise, built from the fixture products.
///
/// `Section` is a class, so every call to `makeSections()` returns new instances:
/// a test can mutate a controller's sections and still compare them with an untouched copy.
enum SectionLayout: CaseIterable, CustomTestStringConvertible {
    case singleSectionNoSectionData
    case singleSectionWithSectionData
    case multipleSectionsNoSectionData
    case multipleSectionsMixingSectionData
    case multipleSectionsWithSectionData

    static let header = "Header"
    static let footer = "Footer"

    static var multipleSections: [SectionLayout] {
        [.multipleSectionsNoSectionData, .multipleSectionsMixingSectionData, .multipleSectionsWithSectionData]
    }

    var testDescription: String {
        switch self {
        case .singleSectionNoSectionData: "one section, no section data"
        case .singleSectionWithSectionData: "one section with section data"
        case .multipleSectionsNoSectionData: "four sections, no section data"
        case .multipleSectionsMixingSectionData: "four sections, every other one with section data"
        case .multipleSectionsWithSectionData: "four sections, all with section data"
        }
    }

    func makeSections(from dataModels: DataModels = DataModels()) -> [Section] {
        let sectionData = SectionDataModel(header: Self.header, footer: Self.footer)
        let groups = dataModels.allCases
        switch self {
        case .singleSectionNoSectionData:
            return [Section(rows: dataModels.phones)]
        case .singleSectionWithSectionData:
            return [Section(sectionData: sectionData, rows: dataModels.phones)]
        case .multipleSectionsNoSectionData:
            return groups.map { Section(rows: $0) }
        case .multipleSectionsMixingSectionData:
            return groups.enumerated().map { index, rows in
                index.isMultiple(of: 2) ? Section(sectionData: sectionData, rows: rows) : Section(rows: rows)
            }
        case .multipleSectionsWithSectionData:
            return groups.map { Section(sectionData: sectionData, rows: $0) }
        }
    }
}

extension [Section] {
    /// The first, middle and last row of every section: a deterministic stand-in for random rows.
    var representativeIndexPaths: [IndexPath] {
        enumerated().flatMap { sectionIndex, section in
            Set([0, section.rows.count / 2, section.rows.count - 1])
                .sorted()
                .map { IndexPath(row: $0, section: sectionIndex) }
        }
    }
}

/// An `Equatable` view of a row, so tests can compare the `Any` rows a controller holds.
enum TestRow: Equatable, CustomStringConvertible {
    case product(Product)
    case string(String)
    case other(String)

    init(_ row: Any) {
        switch row {
        case let product as Product: self = .product(product)
        case let string as String: self = .string(string)
        default: self = .other(String(describing: type(of: row)))
        }
    }

    var description: String {
        switch self {
        case .product(let product): "product(\(product.name))"
        case .string(let string): "string(\(string))"
        case .other(let type): "other(\(type))"
        }
    }
}

extension [Section] {
    /// The rows of every section, comparable with `==`.
    var testRows: [[TestRow]] {
        map { $0.rows.map(TestRow.init) }
    }

    /// The header and footer of every section, `nil` where a section has no section data.
    var sectionTitles: [SectionTitles?] {
        map { $0.sectionData.map(SectionTitles.init) }
    }
}

extension DataSourceController {
    var testRows: [[TestRow]] { sections.testRows }
    var sectionTitles: [SectionTitles?] { sections.sectionTitles }

    /// The rows as products: the convenient form when every row is expected to be a `Product`.
    var productRows: [[Product?]] {
        sections.map { $0.rows.map { $0 as? Product } }
    }
}

/// An `Equatable` view of `SectionDataModelType`, so tests can compare section data.
struct SectionTitles: Equatable {
    let header: String?
    let footer: String?

    init(header: String?, footer: String?) {
        self.header = header
        self.footer = footer
    }

    init(_ model: SectionDataModelType) {
        self.init(header: model.header, footer: model.footer)
    }
}
