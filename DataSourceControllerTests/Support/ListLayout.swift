//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Testing

/// A group of devices shown as one section.
struct DeviceGroup: Hashable {
    let id: Int
    var header: String?
    var footer: String?
    var devices: [Device]
}

extension [DeviceGroup] {
    /// The sections that show these groups, one ``ListItem`` per device.
    var sections: [Section] {
        map { group in
            Section(id: group.id, header: group.header, footer: group.footer) {
                ForEach(group.devices) { ListItem(id: $0.id, text: $0.name) }
            }
        }
    }

    /// What a list showing these groups should display.
    var expectedDisplay: [DisplayedSection] {
        map { group in
            DisplayedSection(
                header: group.header,
                footer: group.footer,
                rows: group.devices.map { DisplayedRow(id: $0.id, text: $0.name) }
            )
        }
    }
}

/// The shapes of list content that tests run against. Successor of the 1.x `SectionLayout`.
enum ListLayout: CaseIterable, CustomTestStringConvertible {
    case singleSection
    case singleSectionWithHeaders
    case multipleSections
    case multipleSectionsMixingHeaders
    case multipleSectionsWithHeaders

    var testDescription: String {
        switch self {
        case .singleSection: "one section"
        case .singleSectionWithHeaders: "one section with header and footer"
        case .multipleSections: "four sections"
        case .multipleSectionsMixingHeaders: "four sections, some with headers"
        case .multipleSectionsWithHeaders: "four sections with headers and footers"
        }
    }

    func makeGroups() -> [DeviceGroup] {
        let sectionCount = switch self {
        case .singleSection, .singleSectionWithHeaders: 1
        default: 4
        }
        return (0..<sectionCount).map { index in
            let hasHeaders = switch self {
            case .singleSection, .multipleSections: false
            case .singleSectionWithHeaders, .multipleSectionsWithHeaders: true
            case .multipleSectionsMixingHeaders: index.isMultiple(of: 2)
            }
            return DeviceGroup(
                id: index,
                header: hasHeaders ? "Header \(index)" : nil,
                footer: hasHeaders ? "Footer \(index)" : nil,
                devices: (0..<(3 + index)).map { Device(id: index * 100 + $0, name: "Device \(index)-\($0)") }
            )
        }
    }
}

/// A change to the content, applied to the model a list is built from. Successor of the 1.x row
/// and section manager operations.
enum Edit: CaseIterable, CustomTestStringConvertible {
    case insertRowAtStart
    case insertRowInMiddle
    case appendRowToLastSection
    case removeFirstRow
    case removeLastRow
    case removeAllRowsOfFirstSection
    case renameMiddleRow
    case moveRowWithinSection
    case moveRowAcrossSections
    case insertSectionAtStart
    case appendSection
    case removeFirstSection
    case moveLastSectionToFront
    case changeFirstHeader
    case removeAllHeadersAndFooters
    case replaceEverything
    case removeEverything

    var testDescription: String {
        "\(self)"
    }

    private static func newDevice(_ number: Int) -> Device {
        Device(id: 9000 + number, name: "New device \(number)")
    }

    func apply(to groups: inout [DeviceGroup]) {
        let last = groups.count - 1
        switch self {
        case .insertRowAtStart:
            groups[0].devices.insert(Self.newDevice(1), at: 0)
        case .insertRowInMiddle:
            groups[0].devices.insert(Self.newDevice(1), at: groups[0].devices.count / 2)
        case .appendRowToLastSection:
            groups[last].devices.append(Self.newDevice(1))
        case .removeFirstRow:
            groups[0].devices.removeFirst()
        case .removeLastRow:
            groups[last].devices.removeLast()
        case .removeAllRowsOfFirstSection:
            groups[0].devices.removeAll()
        case .renameMiddleRow:
            groups[0].devices[1].name = "Renamed"
        case .moveRowWithinSection:
            groups[0].devices.insert(groups[0].devices.removeLast(), at: 0)
        case .moveRowAcrossSections:
            groups[last].devices.append(groups[0].devices.removeFirst())
        case .insertSectionAtStart:
            groups.insert(DeviceGroup(id: 99, header: "New", devices: [Self.newDevice(1)]), at: 0)
        case .appendSection:
            groups.append(DeviceGroup(id: 99, footer: "New", devices: [Self.newDevice(1), Self.newDevice(2)]))
        case .removeFirstSection:
            groups.removeFirst()
        case .moveLastSectionToFront:
            groups.insert(groups.removeLast(), at: 0)
        case .changeFirstHeader:
            groups[0].header = "Changed header"
        case .removeAllHeadersAndFooters:
            for index in groups.indices {
                groups[index].header = nil
                groups[index].footer = nil
            }
        case .replaceEverything:
            groups = [DeviceGroup(id: 50, header: "Replaced", devices: [Self.newDevice(1), Self.newDevice(2)])]
        case .removeEverything:
            groups = []
        }
    }
}

/// One controller showing one layout.
struct ListCase: CustomTestStringConvertible, Sendable {
    let kind: ControllerKind
    let layout: ListLayout

    static let all = ControllerKind.allCases.flatMap { kind in
        ListLayout.allCases.map { ListCase(kind: kind, layout: $0) }
    }

    var testDescription: String {
        "\(kind.testDescription), \(layout.testDescription)"
    }
}
