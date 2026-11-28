import Foundation
import Testing
@testable import LumiCore

@Suite struct ThemeResolverTests {
    /// `count` photos that all carry the given labels.
    private func labelled(_ prefix: String, count: Int, _ labels: [(String, Double)]) -> [PhotoRecord] {
        photos(prefix: prefix, count: count, at: Place.bondi, start: "2026-02-14T00:00:00Z").map { record in
            var copy = record
            copy.labels = labels.map { ContentLabel(identifier: $0.0, confidence: $0.1) }
            return copy
        }
    }

    @Test func noPhotosNoThemes() {
        #expect(ThemeResolver.themes(for: []).isEmpty)
    }

    @Test func photosWithoutLabelsHaveNoTheme() {
        #expect(ThemeResolver.themes(for: labelled("p", count: 20, [])).isEmpty)
    }

    @Test func aDominantThemeIsFound() throws {
        let records = labelled("beach", count: 12, [("beach", 0.9)]) + labelled("other", count: 8, [])
        let match = try #require(ThemeResolver.themes(for: records).first)
        #expect(match.theme == Theme(id: "beach"))
        #expect(abs(match.share - 0.6) < 1e-9)
    }

    @Test func aThemeBelowTheShareThresholdIsDropped() {
        // 5 of 20 photos is 25%, under the 30% default.
        let records = labelled("beach", count: 5, [("beach", 0.9)]) + labelled("other", count: 15, [])
        #expect(ThemeResolver.themes(for: records).isEmpty)
    }

    @Test func aThemeExactlyAtTheThresholdIsKept() {
        let records = labelled("beach", count: 6, [("beach", 0.9)]) + labelled("other", count: 14, [])
        #expect(ThemeResolver.themes(for: records).map(\.theme.id) == ["beach"])
    }

    @Test func lowConfidenceLabelsAreIgnored() {
        let records = labelled("beach", count: 20, [("beach", 0.4)])
        #expect(ThemeResolver.themes(for: records).isEmpty)
    }

    @Test func unknownLabelsAreIgnored() {
        let records = labelled("x", count: 20, [("stone_wall", 0.95)])
        #expect(ThemeResolver.themes(for: records).isEmpty)
    }

    @Test func aPhotoCountsOncePerThemeEvenWithSeveralMatchingLabels() throws {
        let records = labelled("beach", count: 10, [("beach", 0.9), ("ocean", 0.9), ("shore", 0.8)])
        let match = try #require(ThemeResolver.themes(for: records).first)
        #expect(match.share == 1)
    }

    @Test func severalThemesAreOrderedByShare() {
        let records = labelled("a", count: 10, [("food", 0.9)])
            + labelled("b", count: 6, [("beach", 0.9)])
            + labelled("c", count: 4, [("food", 0.9), ("beach", 0.9)])
        let themes = ThemeResolver.themes(for: records)
        #expect(themes.map(\.theme.id) == ["food", "beach"])
        #expect(themes.map(\.share) == [0.7, 0.5])
    }

    @Test func tiesAreOrderedByThemeId() {
        let records = labelled("a", count: 10, [("snow", 0.9), ("dog", 0.9)])
        #expect(ThemeResolver.themes(for: records).map(\.theme.id) == ["pets", "snow"])
    }

    @Test func thresholdsComeFromConfig() {
        let records = labelled("beach", count: 5, [("beach", 0.5)]) + labelled("other", count: 15, [])
        var loose = GroupingConfig()
        loose.themeMinShare = 0.2
        loose.labelMinConfidence = 0.4
        #expect(ThemeResolver.themes(for: records, config: loose).map(\.theme.id) == ["beach"])
    }

    @Test func aCustomTaxonomyCanBeSupplied() {
        let taxonomy = LabelTaxonomy(labelsByTheme: ["architecture": ["stone_wall", "temple"]])
        let records = labelled("x", count: 20, [("stone_wall", 0.95)])
        #expect(ThemeResolver.themes(for: records, taxonomy: taxonomy).map(\.theme.id) == ["architecture"])
        #expect(taxonomy.theme(for: "temple") == Theme(id: "architecture"))
        #expect(taxonomy.theme(for: "beach") == nil)
    }

    @Test func provisionalTaxonomyCoversTheDocumentedThemes() {
        let themes = Set(LabelTaxonomy.provisional.themeByLabel.values)
        #expect(themes == ["beach", "snow", "food", "birthday", "wedding", "hiking", "pets", "concert"])
    }

    @Test func shareOfPhotosSupportingAHoliday() throws {
        let labels = try #require(HolidayCalendar.standard.definition(for: "christmas")).supportingLabels
        let records = labelled("tree", count: 15, [("christmas_tree", 0.9)])
            + labelled("weak", count: 5, [("christmas_tree", 0.3)])
            + labelled("plain", count: 10, [("food", 0.9)])
        #expect(ThemeResolver.share(of: records, withAnyOf: labels) == 0.5)
        #expect(ThemeResolver.share(of: [], withAnyOf: labels) == 0)
        #expect(ThemeResolver.share(of: records, withAnyOf: []) == 0)
    }
}
