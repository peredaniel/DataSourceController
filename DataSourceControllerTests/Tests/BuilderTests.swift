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
}
