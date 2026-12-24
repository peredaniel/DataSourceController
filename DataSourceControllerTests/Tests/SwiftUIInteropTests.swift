//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

// This file imports SwiftUI on purpose. Where a type is named, as in `[Section]`, the name is
// ambiguous between the two modules; the aliases must compile and build the same content.
@testable import DataSourceController
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite("SwiftUI interoperability")
struct SwiftUIInteropTests {
    @Test("ListSection and ListForEach build content in a file that imports SwiftUI")
    func aliasesBuildContent() {
        @SectionBuilder
        func content() -> [ListSection] {
            ListSection("Devices") {
                ListForEach(Device.all) { ListItem(id: $0.id, text: $0.name) }
            }
            ListForEach(["a", "b"]) { name in
                ListSection(id: name, header: name) {
                    ListItem(name)
                }
            }
        }

        let sections = content()
        #expect(sections.map(\.header) == ["Devices", "a", "b"])
        #expect(sections[0].rows.count == Device.all.count)
        #expect(sections[1].rows.count == 1)
    }

    @Test("A row can show a SwiftUI view through UIHostingConfiguration")
    func hostingConfigurationRow() {
        let row = HostedRow(id: 1, title: "Hosted")
        #expect(row.makeContentConfiguration() is UIHostingConfiguration<Text, EmptyView>)
    }
}

private struct HostedRow: ContentConfigurationRow {
    let id: Int
    let title: String

    func makeContentConfiguration() -> any UIContentConfiguration {
        UIHostingConfiguration { Text(title) }
    }
}
