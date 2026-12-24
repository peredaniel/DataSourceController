//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

/// Builds the rows of a ``Section`` from rows, ``ForEach``, `if`, `switch` and `for` statements.
@resultBuilder
public enum RowBuilder {
    public static func buildExpression(_ row: some ListRow) -> [any ListRow] {
        [row]
    }

    public static func buildExpression(_ rows: [some ListRow]) -> [any ListRow] {
        rows
    }

    public static func buildExpression(_ rows: [any ListRow]) -> [any ListRow] {
        rows
    }

    public static func buildExpression(_ forEach: ForEach<some Sequence, any ListRow>) -> [any ListRow] {
        forEach.content
    }

    public static func buildBlock(_ components: [any ListRow]...) -> [any ListRow] {
        components.flatMap(\.self)
    }

    public static func buildOptional(_ component: [any ListRow]?) -> [any ListRow] {
        component ?? []
    }

    public static func buildEither(first component: [any ListRow]) -> [any ListRow] {
        component
    }

    public static func buildEither(second component: [any ListRow]) -> [any ListRow] {
        component
    }

    public static func buildArray(_ components: [[any ListRow]]) -> [any ListRow] {
        components.flatMap(\.self)
    }

    public static func buildLimitedAvailability(_ component: [any ListRow]) -> [any ListRow] {
        component
    }
}

/// Builds the sections of a list from sections, ``ForEach``, `if`, `switch` and `for` statements.
@resultBuilder
public enum SectionBuilder {
    public static func buildExpression(_ section: Section) -> [Section] {
        [section]
    }

    public static func buildExpression(_ sections: [Section]) -> [Section] {
        sections
    }

    public static func buildExpression(_ forEach: ForEach<some Sequence, Section>) -> [Section] {
        forEach.content
    }

    public static func buildBlock(_ components: [Section]...) -> [Section] {
        components.flatMap(\.self)
    }

    public static func buildOptional(_ component: [Section]?) -> [Section] {
        component ?? []
    }

    public static func buildEither(first component: [Section]) -> [Section] {
        component
    }

    public static func buildEither(second component: [Section]) -> [Section] {
        component
    }

    public static func buildArray(_ components: [[Section]]) -> [Section] {
        components.flatMap(\.self)
    }

    public static func buildLimitedAvailability(_ component: [Section]) -> [Section] {
        component
    }
}
