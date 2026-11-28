import Foundation
import Testing
@testable import LumiCore

@Suite struct DayEventSegmenterTests {
    @Test func emptyInput() {
        #expect(DayEventSegmenter.segment([]).isEmpty)
    }

    @Test func aBurstOfPhotosIsOneEvent() throws {
        let records = photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z")
        let events = DayEventSegmenter.segment(records, home: Place.sydney)
        #expect(events.count == 1)
        let event = try #require(events.first)
        #expect(event.kind == .dayEvent)
        #expect(event.photoIDs == records.map(\.id))
        #expect(event.start == date("2026-02-14T00:00:00Z"))
        #expect(event.end == date("2026-02-14T03:10:00Z"))
        #expect(event.dayCount == 1)
        let distance = try #require(event.distanceFromHomeKm)
        #expect(distance > 5 && distance < 10)
    }

    @Test func distanceIsNilWithoutHome() throws {
        let records = photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z")
        let event = try #require(DayEventSegmenter.segment(records).first)
        #expect(event.distanceFromHomeKm == nil)
    }

    @Test func fewScatteredPhotosAreNotAnEvent() {
        let records = photos(prefix: "x", count: 6, at: Place.sydney, start: "2026-04-01T00:00:00Z", stepMinutes: 100)
        #expect(DayEventSegmenter.segment(records).isEmpty)
    }

    @Test func aQuietGapSplitsEvents() {
        let morning = photos(prefix: "am", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z", stepMinutes: 5)
        let evening = photos(prefix: "pm", count: 20, at: Place.bondi, start: "2026-02-14T08:00:00Z", stepMinutes: 5)
        let events = DayEventSegmenter.segment(morning + evening)
        #expect(events.map { $0.photoIDs.count } == [20, 20])
    }

    @Test func aGapJustUnderTheLimitDoesNotSplit() {
        let first = photos(prefix: "a", count: 10, at: Place.bondi, start: "2026-02-14T00:00:00Z", stepMinutes: 1)
        // Starts 2 h 51 min after the last photo of the first group.
        let second = photos(prefix: "b", count: 10, at: Place.bondi, start: "2026-02-14T03:00:00Z", stepMinutes: 1)
        let events = DayEventSegmenter.segment(first + second)
        #expect(events.count == 1)
        #expect(events.first?.photoIDs.count == 20)
    }

    @Test func aJumpInPlaceSplitsEvents() {
        let city = photos(prefix: "city", count: 20, at: Place.sydney, start: "2026-02-14T00:00:00Z", stepMinutes: 2)
        let beach = photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T01:00:00Z", stepMinutes: 2)
        let events = DayEventSegmenter.segment(city + beach)
        #expect(events.count == 2)
        #expect(events.first?.photoIDs.first == "city-0")
        #expect(events.last?.photoIDs.first == "beach-0")
    }

    @Test func photosWithoutLocationStayWithTheirNeighboursInTime() throws {
        let located = photos(prefix: "p", count: 10, at: Place.bondi, start: "2026-02-14T00:00:00Z", stepMinutes: 10)
        let unlocated = photos(prefix: "u", count: 10, at: nil, start: "2026-02-14T00:05:00Z", stepMinutes: 10)
        let events = DayEventSegmenter.segment(located + unlocated)
        #expect(events.count == 1)
        #expect(events.first?.photoIDs.count == 20)
    }

    @Test func aJumpIsMeasuredAcrossPhotosWithoutLocation() {
        let city = photos(prefix: "city", count: 16, at: Place.sydney, start: "2026-02-14T00:00:00Z", stepMinutes: 2)
        let unlocated = photos(prefix: "u", count: 2, at: nil, start: "2026-02-14T00:40:00Z", stepMinutes: 2)
        let beach = photos(prefix: "beach", count: 16, at: Place.bondi, start: "2026-02-14T01:00:00Z", stepMinutes: 2)
        let events = DayEventSegmenter.segment(city + unlocated + beach)
        #expect(events.map { $0.photoIDs.count } == [18, 16])
    }

    @Test func aLibraryWithoutAnyLocationStillGroupsByTime() throws {
        let records = photos(prefix: "n", count: 25, at: nil, start: "2026-07-01T10:00:00Z", stepMinutes: 3)
        let event = try #require(DayEventSegmenter.segment(records, home: Place.sydney).first)
        #expect(event.photoIDs.count == 25)
        #expect(event.dayCount == 0)
        #expect(event.distanceFromHomeKm == nil)
    }

    @Test func minimumPhotosCanBeLowered() {
        let records = photos(prefix: "xmas", count: 9, at: Place.sydney, start: "2026-12-25T00:00:00Z")
        #expect(DayEventSegmenter.segment(records).isEmpty)
        #expect(DayEventSegmenter.segment(records, minPhotos: 8).count == 1)
        #expect(DayEventSegmenter.segment(records, minPhotos: 0).count == 1)
    }

    @Test func thresholdsComeFromConfig() {
        let morning = photos(prefix: "am", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z", stepMinutes: 5)
        let evening = photos(prefix: "pm", count: 20, at: Place.bondi, start: "2026-02-14T08:00:00Z", stepMinutes: 5)
        var loose = GroupingConfig()
        loose.eventGapHours = 12
        #expect(DayEventSegmenter.segment(morning + evening, config: loose).count == 1)
    }

    @Test func resultDoesNotDependOnInputOrder() {
        let records = photos(prefix: "a", count: 20, at: Place.sydney, start: "2026-02-14T00:00:00Z", stepMinutes: 2)
            + photos(prefix: "b", count: 20, at: Place.bondi, start: "2026-02-14T01:00:00Z", stepMinutes: 2)
        #expect(DayEventSegmenter.segment(records) == DayEventSegmenter.segment(records.shuffled()))
    }

    @Test func screenshotsAreRemovedByTheFilter() {
        let shots = photos(prefix: "s", count: 5, at: nil, start: "2026-02-14T00:00:00Z", kind: .screenshot)
        let real = photos(prefix: "p", count: 5, at: Place.sydney, start: "2026-02-14T00:00:00Z")
        #expect(PhotoFilter.eligible(shots + real).map(\.id) == real.map(\.id))
    }

    @Test func fiftyThousandRecordsAreFast() {
        let records = photos(prefix: "big", count: 50_000, at: Place.sydney, start: "2020-01-01T00:00:00Z", stepMinutes: 47)
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            let split = TripSegmenter.segment(records, home: Place.sydney)
            _ = DayEventSegmenter.segment(split.remaining, home: Place.sydney)
        }
        #expect(elapsed < .seconds(5))
    }
}
