//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing

@Suite("Content resolution and diffing")
struct ResolvedContentTests {
    @Test("Sections without an id are identified by position")
    func positionalSections() {
        let before = ResolvedContent([Section("A") {}, Section("B") {}])
        let after = ResolvedContent([Section("Renamed") {}, Section("B") {}])
        #expect(before.sections.map(\.id) == after.sections.map(\.id))
    }

    @Test("Sections with an id keep it when they move")
    func explicitSections() {
        let before = ResolvedContent([Section(id: 1) {}, Section(id: 2) {}])
        let after = ResolvedContent([Section(id: 2) {}, Section(id: 1) {}])
        #expect(before.sections.map(\.id) == after.sections.map(\.id).reversed())
    }

    @Test("Rows of different types can share an id")
    func rowTypesDoNotClash() {
        let content = ResolvedContent([Section { ListItem(id: 1, text: "item")
            BadgeRow(id: 1, badge: "badge")
        }])
        #expect(content.rowCount == 2)
        #expect(content.duplicates.isEmpty)
    }

    @Test("Duplicate rows and sections are dropped, keeping the first")
    func duplicates() {
        let content = ResolvedContent([
            Section(id: "s") { ListItem(id: 1, text: "kept")
                ListItem(id: 1, text: "dropped")
            },
            Section(id: "s") { ListItem(id: 2, text: "dropped section") },
            Section(id: "t") { ListItem(id: 1, text: "dropped across sections") }
        ])
        #expect(content.texts == [["kept"], []])
        #expect(content.duplicates.count == 3)
    }

    @Test("A row keeps its identity when actions are added")
    func actionsDoNotChangeIdentity() {
        let plain = ResolvedContent([Section { ListItem("row") }])
        let withActions = ResolvedContent([Section { ListItem("row").onSelect {} }])
        #expect(plain.sections[0].rowIDs == withActions.sections[0].rowIDs)

        let snapshot = withActions.snapshot(updatingFrom: plain)
        #expect(snapshot.reconfiguredItemIdentifiers.isEmpty)
    }

    @Test("Only rows whose content changed are reconfigured")
    func reconfigure() {
        let before = ResolvedContent([Section { ForEach(Device.all) { ListItem(id: $0.id, text: $0.name) } }])
        var devices = Device.all
        devices[1].name = "iPad Pro"
        devices.append(Device(id: 4, name: "Watch"))
        let after = ResolvedContent([Section { ForEach(devices) { ListItem(id: $0.id, text: $0.name) } }])

        let snapshot = after.snapshot(updatingFrom: before)
        #expect(snapshot.itemIdentifiers == after.sections[0].rowIDs)
        #expect(snapshot.reconfiguredItemIdentifiers == [after.sections[0].rowIDs[1]])
        #expect(snapshot.reloadedSectionIdentifiers.isEmpty)
    }

    @Test("Sections whose header or footer changed are reloaded")
    func reloadSections() {
        let before = ResolvedContent([Section(id: 1, header: "A") { ListItem("x") }, Section(id: 2) {}])
        let after = ResolvedContent([
            Section(id: 1, header: "A", footer: "new") { ListItem("x")
                ListItem("y")
            },
            Section(id: 2) {}
        ])

        let snapshot = after.snapshot(updatingFrom: before)
        #expect(snapshot.reloadedSectionIdentifiers == [after.sections[0].id])
        #expect(snapshot.reconfiguredItemIdentifiers.isEmpty)
    }
}
