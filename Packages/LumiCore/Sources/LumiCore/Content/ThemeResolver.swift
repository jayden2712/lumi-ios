import Foundation

/// A theme together with the share of an event's photos that show it.
public struct ThemeMatch: Sendable, Hashable, Codable {
    public var theme: Theme
    /// 0...1
    public var share: Double

    public init(theme: Theme, share: Double) {
        self.theme = theme
        self.share = share
    }
}

public enum ThemeResolver {
    /// Themes shown by at least `config.themeMinShare` of the given photos,
    /// strongest first. A photo counts once per theme however many of its
    /// labels map to it. Labels below `config.labelMinConfidence` are ignored.
    public static func themes(
        for records: [PhotoRecord],
        taxonomy: LabelTaxonomy = .provisional,
        config: GroupingConfig = .default
    ) -> [ThemeMatch] {
        guard !records.isEmpty else { return [] }
        var counts: [String: Int] = [:]
        for record in records {
            var seen: Set<String> = []
            for label in record.labels where label.confidence >= config.labelMinConfidence {
                if let theme = taxonomy.themeByLabel[label.identifier] { seen.insert(theme) }
            }
            for theme in seen { counts[theme, default: 0] += 1 }
        }
        let total = Double(records.count)
        return counts
            .map { ThemeMatch(theme: Theme(id: $0.key), share: Double($0.value) / total) }
            .filter { $0.share >= config.themeMinShare }
            .sorted { $0.share != $1.share ? $0.share > $1.share : $0.theme.id < $1.theme.id }
    }

    /// Share of the photos carrying at least one of `labels` with enough
    /// confidence. Used to check a holiday's supporting content.
    public static func share(
        of records: [PhotoRecord],
        withAnyOf labels: Set<String>,
        config: GroupingConfig = .default
    ) -> Double {
        guard !records.isEmpty, !labels.isEmpty else { return 0 }
        let matching = records.filter { record in
            record.labels.contains { $0.confidence >= config.labelMinConfidence && labels.contains($0.identifier) }
        }
        return Double(matching.count) / Double(records.count)
    }
}
