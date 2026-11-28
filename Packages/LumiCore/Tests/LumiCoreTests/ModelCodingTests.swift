import Foundation
import Testing
@testable import LumiCore

@Suite struct ModelCodingTests {
    @Test func photoRecordRoundTrips() throws {
        let original = PhotoRecord(
            id: "ABC/L0/001",
            takenAt: date("2026-12-25T01:30:00Z"),
            utcOffsetSeconds: 39_600,
            location: Place.sydney,
            labels: [ContentLabel(identifier: "christmas_tree", confidence: 0.91)],
            kind: .video,
            isFavorite: true
        )
        let data = try LumiJSON.makeEncoder().encode(original)
        let decoded = try LumiJSON.makeDecoder().decode(PhotoRecord.self, from: data)
        #expect(decoded == original)
    }

    @Test func decodesAFixtureStyleRecord() throws {
        let json = """
        [{"id":"p1","takenAt":"2026-10-03T08:15:00Z","labels":[],"kind":"screenshot","isFavorite":false}]
        """
        let records = try LumiJSON.makeDecoder().decode([PhotoRecord].self, from: Data(json.utf8))
        #expect(records.count == 1)
        #expect(records[0].kind == .screenshot)
        #expect(records[0].location == nil)
        #expect(records[0].utcOffsetSeconds == nil)
        #expect(records[0].takenAt == date("2026-10-03T08:15:00Z"))
    }

    @Test func defaultConfigMatchesTheDocumentedThresholds() {
        let config = GroupingConfig.default
        #expect(config.homeCellKm == 5)
        #expect(config.tripMinDistanceKm == 100)
        #expect(config.tripMinDays == 2)
        #expect(config.tripMaxGapDays == 4)
        #expect(config.eventGapHours == 3)
        #expect(config.eventJumpKm == 5)
        #expect(config.eventMinPhotos == 15)
        #expect(config.holidayMinPhotos == 8)
        #expect(config.themeMinShare == 0.3)
        #expect(config.labelMinConfidence == 0.6)
    }
}
