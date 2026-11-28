import Foundation

/// A content theme an album can be named after, such as "beach".
public struct Theme: Sendable, Hashable, Codable {
    public var id: String

    public init(id: String) {
        self.id = id
    }
}

/// Groups fine-grained classifier labels into a small set of themes.
public struct LabelTaxonomy: Sendable, Hashable {
    /// Theme id for each label identifier.
    public var themeByLabel: [String: String]

    public init(themeByLabel: [String: String]) {
        self.themeByLabel = themeByLabel
    }

    public init(labelsByTheme: [String: [String]]) {
        var map: [String: String] = [:]
        for (theme, labels) in labelsByTheme {
            for label in labels { map[label] = theme }
        }
        self.themeByLabel = map
    }

    public func theme(for label: String) -> Theme? {
        themeByLabel[label].map(Theme.init(id:))
    }

    /// Provisional mapping with assumed label names. The official one is
    /// written in M4 from the labels Vision actually returns on a device.
    public static let provisional = LabelTaxonomy(labelsByTheme: [
        "beach": ["beach", "shore", "ocean", "surfboard"],
        "snow": ["snow", "ski", "snowman"],
        "food": ["food", "dessert", "restaurant"],
        "birthday": ["birthday_cake", "candle", "balloon"],
        "wedding": ["wedding", "bride", "bouquet"],
        "hiking": ["mountain", "trail", "tent", "forest"],
        "pets": ["dog", "cat"],
        "concert": ["concert", "stage"],
    ])
}
