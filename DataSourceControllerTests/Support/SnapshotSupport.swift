//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Foundation
import Testing

/// The simulator the reference images in `__Snapshots__` were recorded on.
///
/// Rendering differs between devices and iOS versions, so on any other simulator the snapshot
/// tests are skipped rather than failed. CI pins this simulator and sets
/// `SNAPSHOT_REFERENCE_REQUIRED=1`, so a mismatch there fails instead of skipping silently.
/// To re-record the images, run the CI workflow manually with "Record snapshots" checked.
enum SnapshotReference {
    static let deviceName = "iPhone 17 Pro"
    static let majorVersion = 26
    static let minorVersion = 5

    static var description: String {
        "\(deviceName), iOS \(majorVersion).\(minorVersion)"
    }

    static var isRequired: Bool {
        ProcessInfo.processInfo.environment["SNAPSHOT_REFERENCE_REQUIRED"] == "1"
    }

    static var isCurrentSimulator: Bool {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] == deviceName
            && version.majorVersion == majorVersion
            && version.minorVersion == minorVersion
    }

    /// Enables a snapshot test only where its reference images apply.
    static var trait: ConditionTrait {
        .enabled(
            if: isRequired || isCurrentSimulator,
            "Reference images were recorded on \(description)"
        )
    }
}

/// The data source states the snapshot tests render, shared by the table and collection view suites.
enum SnapshotScenario: String, CaseIterable, CustomTestStringConvertible {
    case emptySection
    case singleSectionNoSectionData
    case singleSectionWithSectionData
    case multipleSectionsNoSectionData
    case multipleSectionsWithSectionData
    case unregisteredDataController

    var testDescription: String { rawValue }

    func makeController() -> DataSourceController {
        switch self {
        case .emptySection:
            return DataSourceController(rows: [])
        case .singleSectionNoSectionData:
            return registered(SectionLayout.singleSectionNoSectionData.makeSections())
        case .singleSectionWithSectionData:
            return registered(SectionLayout.singleSectionWithSectionData.makeSections())
        case .multipleSectionsNoSectionData:
            return registered(SectionLayout.multipleSectionsNoSectionData.makeSections())
        case .multipleSectionsWithSectionData:
            return registered(SectionLayout.multipleSectionsWithSectionData.makeSections())
        case .unregisteredDataController:
            // Only String is registered, so every Product row renders the error cell.
            let controller = DataSourceController(sections: SectionLayout.singleSectionWithSectionData.makeSections())
            controller.register(dataController: MockCellDataController.self, for: String.self)
            return controller
        }
    }

    private func registered(_ sections: [Section]) -> DataSourceController {
        let controller = DataSourceController(sections: sections)
        controller.register(dataController: MockCellDataController.self, for: Product.self)
        controller.register(dataController: MockCellDataController.self, for: SectionDataModel.self)
        return controller
    }
}
