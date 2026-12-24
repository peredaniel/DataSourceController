//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Testing

@Suite("Result builders")
struct BuilderTests {
    @Test("Rows come from expressions, ForEach, arrays, if, switch and for", arguments: [false, true])
    func rowBuilder(flag: Bool) {
        let section = Section {
            ListItem("first")
            ForEach(Device.all) { ListItem(id: $0.id, text: $0.name) }
            [ListItem("a"), ListItem("b")]
            if flag {
                ListItem("flag on")
            } else {
                ListItem("flag off")
            }
            switch flag {
            case true: ListItem("switch on")
            case false: BadgeRow(id: 1, badge: "switch off")
            }
            for index in 0..<2 {
                ListItem(id: index * 10, text: "loop \(index)")
            }
            if !flag {
                ListItem("only when off")
            }
        }

        let content = ResolvedContent([section])
        #expect(content.texts == [
            ["first", "iPhone", "iPad", "Mac", "a", "b", flag ? "flag on" : "flag off"]
                + (flag ? ["switch on"] : [])
                + ["loop 0", "loop 1"]
                + (flag ? [] : ["only when off"])
        ])
    }

    @Test("Sections come from expressions, ForEach and if")
    func sectionBuilder() {
        @SectionBuilder func build(showsExtra: Bool) -> [Section] {
            Section("Top") { ListItem("top") }
            ForEach(["x", "y"]) { name in
                Section(id: name, header: name) { ListItem(id: name, text: name) }
            }
            if showsExtra {
                Section(id: "extra") {}
            }
        }

        #expect(build(showsExtra: false).map(\.header) == ["Top", "x", "y"])
        #expect(build(showsExtra: true).count == 4)
    }

    @Test("Modifiers keep the base row and accumulate actions")
    func modifiers() {
        let row = ListItem("row")
            .onSelect {}
            .swipeActions(edge: .leading) { [] }
            .contextMenu { nil }

        #expect(row.base == ListItem("row"))
        #expect(row.id == "row")
        #expect(row.actions.onSelect != nil)
        #expect(row.actions.leadingSwipeActions != nil)
        #expect(row.actions.trailingSwipeActions == nil)
        #expect(row.actions.contextMenu != nil)
    }

    @Test("Sections can be nested ForEach and for loops, each with their own rows")
    func nestedContent() {
        let groups = ListLayout.multipleSectionsMixingHeaders.makeGroups()
        @SectionBuilder func build() -> [Section] {
            ForEach(groups) { group in
                Section(id: group.id, header: group.header) {
                    ForEach(group.devices) { ListItem(id: $0.id, text: $0.name) }
                }
            }
            for index in 0..<2 {
                Section(id: "loop \(index)") { ListItem("loop \(index)") }
            }
        }

        let content = ResolvedContent(build())
        #expect(content.sections.count == groups.count + 2)
        #expect(content.texts.prefix(groups.count).map(\.count) == groups.map(\.devices.count))
        #expect(content.texts.last == ["loop 1"])
    }

    @Test("Empty sections, empty ForEach and an empty list are allowed")
    func emptyContent() {
        @SectionBuilder func build() -> [Section] {
            Section {}
            Section { ForEach([Device]()) { ListItem(id: $0.id, text: $0.name) } }
            ForEach([Int]()) { Section(id: $0) {} }
        }
        @SectionBuilder func nothing() -> [Section] {}

        #expect(ResolvedContent(build()).texts == [[], []])
        #expect(nothing().isEmpty)
    }

    @Test("Optional rows can be unwrapped with if let")
    func ifLet() {
        func section(for device: Device?) -> Section {
            Section {
                if let device {
                    ListItem(id: device.id, text: device.name)
                }
                ListItem(id: 0, text: "always")
            }
        }

        #expect(ResolvedContent([section(for: Device.all[0])]).texts == [["iPhone", "always"]])
        #expect(ResolvedContent([section(for: nil)]).texts == [["always"]])
    }

    @Test("Availability checks are supported")
    func availability() {
        let section = Section {
            if #available(iOS 17, *) {
                ListItem("available")
            }
        }
        #expect(ResolvedContent([section]).texts == [["available"]])
    }

    @Test("Rows of different types mix in one section, in order")
    func mixedRowTypes() {
        let section = Section {
            ListItem("item")
            BadgeRow(id: 1, badge: "badge")
            ListItem("action").onSelect {}
            [BadgeRow(id: 2, badge: "array")]
        }
        #expect(section.rows.count == 4)
        #expect(section.rows[1] is BadgeRow)
        #expect(section.rows[2] is ActionRow<ListItem<String>>)
        #expect(section.rows[3] is BadgeRow)
    }
}
