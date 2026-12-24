//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

enum Category: String, CaseIterable, Sendable {
    case phones, pads, tvs, watches

    var title: String {
        switch self {
        case .phones: "iPhone"
        case .pads: "iPad"
        case .tvs: "Apple TV"
        case .watches: "Apple Watch"
        }
    }

    var systemImage: String {
        switch self {
        case .phones: "iphone"
        case .pads: "ipad"
        case .tvs: "appletv"
        case .watches: "applewatch"
        }
    }
}

struct Variant: Decodable, Hashable, Sendable {
    let name: String
    let options: [String]
}

struct Product: Hashable, Identifiable, Sendable {
    let name: String
    let price: String
    let category: Category
    let variants: [Variant]

    var id: String { name }
}

/// The shape of `Products.json`: products grouped by category.
struct ProductFile: Decodable {
    struct Entry: Decodable {
        let name: String
        let price: String
        let variants: [Variant]
    }

    let phones: [Entry]
    let pads: [Entry]
    let tvs: [Entry]
    let watches: [Entry]

    var products: [Product] {
        let groups: [(Category, [Entry])] = [(.phones, phones), (.pads, pads), (.tvs, tvs), (.watches, watches)]
        return groups.flatMap { category, entries in
            entries.map { Product(name: $0.name, price: $0.price, category: category, variants: $0.variants) }
        }
    }
}
