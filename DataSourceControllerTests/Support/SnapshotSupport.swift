//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Foundation
import Testing
import UIKit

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

/// Content rendered by both controllers in the snapshot tests.
enum SnapshotScenario: String, CaseIterable, Sendable {
    case standardList
    case plainAppearance
    case customCells
    case mixedHeaders
    case emptyView
    case unsupportedRow

    var isPlain: Bool {
        self == .plainAppearance
    }

    @SectionBuilder var sections: [Section] {
        switch self {
        case .standardList, .plainAppearance:
            Section("Devices", footer: "Swipe a device to remove it.") {
                ListItem(id: 1, text: "iPhone", secondaryText: "17 Pro", systemImage: "iphone", accessories: [.disclosureIndicator])
                ListItem(id: 2, text: "iPad", secondaryText: "Air", systemImage: "ipad", accessories: [.disclosureIndicator])
                ListItem(id: 3, text: "Mac", systemImage: "laptopcomputer", accessories: [.checkmark])
            }
            Section("Settings") {
                ListItem("Notifications")
                ListItem("Privacy", secondaryText: "Location, camera and microphone")
            }
        case .customCells:
            Section("Badges") {
                BadgeRow(id: 1, badge: "New")
                BadgeRow(id: 2, badge: "Updated")
                ListItem("A standard row between custom ones")
                BadgeRow(id: 3, badge: "Beta")
            }
        case .mixedHeaders:
            ListLayout.multipleSectionsMixingHeaders.makeGroups().sections
        case .emptyView:
            Section("Devices") {}
        case .unsupportedRow:
            Section {
                ListItem("Supported")
                TableOnlyRow(id: 1)
                CollectionOnlyRow(id: 2)
            }
        }
    }

    @MainActor
    func makeEmptyView() -> UIView? {
        guard self == .emptyView else { return nil }
        let label = UILabel()
        label.text = "No devices yet"
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .title2)
        label.textColor = .secondaryLabel
        return label
    }
}

/// Shows a list view full screen, the way an app would.
final class ListHostViewController: UIViewController {
    private let listView: UIView

    init(listView: UIView) {
        self.listView = listView
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        listView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(listView)
        NSLayoutConstraint.activate([
            listView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            listView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            listView.topAnchor.constraint(equalTo: view.topAnchor),
            listView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}
