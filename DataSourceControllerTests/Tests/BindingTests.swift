//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

@testable import DataSourceController
import Observation
import Testing
import UIKit

@MainActor
@Suite("Observation binding")
struct BindingTests {
    /// Counts how often the bound content is evaluated.
    final class Counter {
        var evaluations = 0
    }

    @Test("A bound list shows its content right away", arguments: ControllerKind.allCases)
    func initialContent(kind: ControllerKind) {
        let store = DeviceStore()
        let harness = kind.makeHarness()
        bind(harness) { [store] in
            Section { ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) } }
        }
        layOut(harness.view)

        #expect(harness.displayedSections().first?.rows.map(\.text) == ["iPhone", "iPad", "Mac"])
    }

    @Test("A bound list updates when observed state changes", arguments: ControllerKind.allCases)
    func updates(kind: ControllerKind) async {
        let store = DeviceStore()
        let harness = kind.makeHarness()
        bind(harness) { [store] in
            Section(footer: store.showsFooter ? "Footer" : nil) {
                ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) }
            }
        }

        store.devices.removeFirst()
        store.devices[0].name = "iPad Pro"
        store.showsFooter = true
        await waitUntil { sections(of: harness).first?.footer != nil }
        layOut(harness.view)

        let section = harness.displayedSections().first
        #expect(section?.rows.map(\.text) == ["iPad Pro", "Mac"])
        #expect(section?.footer == "Footer")
    }

    @Test("A burst of changes is applied as one update")
    func coalescing() async {
        let store = DeviceStore()
        let counter = Counter()
        let controller = DataSourceController()
        controller.bind { [store] in
            counter.evaluations += 1
            return [Section { ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) } }]
        }
        #expect(counter.evaluations == 1)

        for index in 0..<10 {
            store.devices.append(Device(id: 100 + index, name: "New \(index)"))
        }
        store.showsFooter.toggle()
        await waitUntil { controller.sections.first?.rows.count == 13 }
        await settle()

        #expect(counter.evaluations == 2)
    }

    @Test("Changes to state the content didn't read don't update the list")
    func unreadState() async {
        let store = DeviceStore()
        let counter = Counter()
        let controller = DataSourceController()
        controller.bind { [store] in
            counter.evaluations += 1
            return [Section { ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) } }]
        }

        store.unrelated += 1
        store.showsFooter = true
        await settle()

        #expect(counter.evaluations == 1)
    }

    @Test("Only state read in the latest evaluation is tracked")
    func conditionalReads() async {
        let store = DeviceStore()
        let counter = Counter()
        let controller = DataSourceController()
        controller.bind { [store] in
            counter.evaluations += 1
            return [Section {
                if store.showsFooter {
                    ListItem(id: 0, text: "count \(store.unrelated)")
                }
            }]
        }

        store.unrelated += 1
        await settle()
        #expect(counter.evaluations == 1, "unrelated isn't read while showsFooter is false")

        store.showsFooter = true
        await waitUntil { counter.evaluations == 2 }
        store.unrelated += 1
        await waitUntil { counter.evaluations == 3 }
        #expect(counter.evaluations == 3)
        #expect((controller.sections.first?.rows.first as? ListItem<Int>)?.text == "count 2")
    }

    @Test("State on nested observable objects is tracked")
    func nestedObjects() async {
        let parent = Parent()
        let controller = DataSourceController()
        controller.bind { [parent] in
            [Section { ForEach(parent.child.devices) { ListItem(id: $0.id, text: $0.name) } }]
        }

        parent.child.devices.removeAll()
        await waitUntil { controller.sections.first?.rows.isEmpty == true }
        #expect(controller.sections.first?.rows.isEmpty == true)

        parent.child = DeviceStore()
        await waitUntil { controller.sections.first?.rows.count == 3 }
        #expect(controller.sections.first?.rows.count == 3)
    }

    @Test("Binding again replaces the previous binding")
    func rebinding() async {
        let first = DeviceStore()
        let second = DeviceStore()
        let controller = DataSourceController()
        controller.bind { [first] in [Section(id: "first") { ForEach(first.devices) { ListItem(id: $0.id, text: $0.name) } }] }
        controller.bind { [second] in [Section(id: "second") { ForEach(second.devices) { ListItem(id: $0.id, text: $0.name) } }] }

        first.devices.removeAll()
        await settle()
        #expect(controller.sections.first?.rows.count == 3)

        second.devices.removeFirst()
        await waitUntil { controller.sections.first?.rows.count == 2 }
        #expect(controller.sections.first?.rows.count == 2)
    }

    @Test("Unbinding stops updates and keeps the current content")
    func unbinding() async {
        let store = DeviceStore()
        let controller = TableDataSourceController()
        controller.bind { [store] in [Section { ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) } }] }

        controller.unbind()
        store.devices.removeAll()
        await settle()

        #expect(controller.sections.first?.rows.count == 3)
    }

    @Test("A bound controller is released once nothing else holds it", arguments: ControllerKind.allCases)
    func noRetainCycle(kind: ControllerKind) async {
        let store = DeviceStore()
        let counter = Counter()
        weak var weakController: AnyObject?
        do {
            let content = { @MainActor [store] in
                counter.evaluations += 1
                return [Section { ForEach(store.devices) { ListItem(id: $0.id, text: $0.name) } }]
            }
            switch kind {
            case .collection:
                let controller = DataSourceController()
                controller.bind(content)
                weakController = controller
            case .table:
                let controller = TableDataSourceController()
                controller.bind(content)
                weakController = controller
            }
        }
        #expect(weakController == nil)

        store.devices.removeAll()
        await settle()
        #expect(counter.evaluations == 1, "a released controller's content isn't evaluated again")
    }

    @Test("Changes made off the main actor update the list on the main actor")
    func offMainActorChanges() async {
        let flag = Flag()
        let controller = DataSourceController()
        controller.bind { [flag] in
            [Section { if flag.isOn { ListItem("on") } }]
        }

        await Task.detached { flag.isOn = true }.value
        await waitUntil { controller.sections.first?.rows.count == 1 }
        #expect(controller.sections.first?.rows.count == 1)
    }

    private func bind(_ harness: any ListHarness, @SectionBuilder _ content: @escaping @MainActor () -> [Section]) {
        switch harness {
        case let harness as CollectionHarness: harness.controller.bind(content)
        case let harness as TableHarness: harness.controller.bind(content)
        default: Issue.record("Unknown harness")
        }
    }

    private func sections(of harness: any ListHarness) -> [Section] {
        switch harness {
        case let harness as CollectionHarness: harness.controller.sections
        case let harness as TableHarness: harness.controller.sections
        default: []
        }
    }
}
