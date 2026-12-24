//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import Foundation

/// The fixture products, decoded from `DataModels.json`.
struct DataModels: Decodable {
    let phones: [Product]
    let pads: [Product]
    let tvs: [Product]
    let watches: [Product]

    var allCases: [[Product]] {
        [phones, pads, tvs, watches]
    }
}

extension DataModels {
    /// Returns the fixture products. They are value types, so the decoded copy is shared.
    init() {
        self = Self.fixture
    }

    /// Decoded once. Failing to load the fixture stops the run instead of letting tests
    /// pass against empty data.
    private static let fixture: DataModels = {
        #if SWIFT_PACKAGE
            let bundle = Bundle.module
        #else
            let bundle = Bundle(for: MutationRecorder.self)
        #endif
        guard let url = bundle.url(forResource: "DataModels", withExtension: "json") else {
            preconditionFailure("DataModels.json is missing from the test bundle")
        }
        do {
            let dataModels = try JSONDecoder().decode(DataModels.self, from: Data(contentsOf: url))
            precondition(dataModels.allCases.allSatisfy { $0.count >= 2 }, "Each fixture group needs at least two products")
            return dataModels
        } catch {
            preconditionFailure("DataModels.json could not be decoded: \(error)")
        }
    }()
}
