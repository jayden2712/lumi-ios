import Foundation
import Testing
@testable import LumiCore

/// A year of ordinary life in Sydney: one photo every third day.
private func ordinaryYear(_ year: Int = 2026) -> [PhotoRecord] {
    photos(prefix: "home\(year)", count: 120, at: Place.sydney, start: "\(year)-01-02T02:00:00Z", stepMinutes: 3 * 24 * 60)
}

/// The given photos set in a year of ordinary life at home. Home photos within
/// a day and a half of any of the given photos are left out, because a person
/// who is away or busy with an occasion is not also taking everyday photos at home.
private func library(_ special: [PhotoRecord]) -> [PhotoRecord] {
    let quiet: TimeInterval = 36 * 3600
    let times = special.map(\.takenAt).sorted()
    let everyday = ordinaryYear().filter { record in
        !times.contains { abs($0.timeIntervalSince(record.takenAt)) < quiet }
    }
    return everyday + special
}

private func withLabels(_ records: [PhotoRecord], _ labels: [String], everyNth n: Int = 1) -> [PhotoRecord] {
    records.enumerated().map { index, record in
        guard index % n == 0 else { return record }
        var copy = record
        copy.labels = labels.map { ContentLabel(identifier: $0, confidence: 0.9) }
        return copy
    }
}

@Suite struct EventBuilderTests {
    private static let gazetteer = Result { try Gazetteer.loadBundled() }

    private func build(_ records: [PhotoRecord], home: GeoPoint? = nil, config: GroupingConfig = .default) throws -> EventBuilder.Output {
        EventBuilder.build(from: records, home: home, gazetteer: try Self.gazetteer.get(), config: config)
    }

    // MARK: Fixture cases from docs/04

    @Test func case1_aYearAtHomeWithNineDaysInChinaGivesOneTrip() throws {
        let china = photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 60)
            + photos(prefix: "xa", count: 60, at: Place.xian, start: "2026-10-04T02:00:00Z", stepMinutes: 60)
            + photos(prefix: "sh", count: 60, at: Place.shanghai, start: "2026-10-07T02:00:00Z", stepMinutes: 60)
        let output = try build(library(china))

        #expect(output.homeCountryCode == "AU")
        let home = try #require(output.home)
        #expect(Distance.kilometers(from: home, to: Place.sydney) < 1)

        let trips = output.events.filter { $0.kind == .trip }
        #expect(trips.count == 1)
        let trip = try #require(trips.first)
        #expect(trip.photoIDs.count == 180)
        #expect(Set(trip.places.map(\.countryCode)) == ["CN"])
        #expect(trip.places.map(\.cityName).prefix(3).sorted() == ["Beijing", "Shanghai", "Xi’an"].sorted())
        #expect(trip.startDay == CivilDate(year: 2026, month: 10, day: 1))
        #expect(trip.endDay == CivilDate(year: 2026, month: 10, day: 9))
        #expect(trip.holiday == nil)
        #expect(output.events.count == 1)
    }

    @Test func case2_christmasAtHomeGivesOneHolidayEvent() throws {
        // Evening of the 24th and morning of the 25th, Sydney time (UTC+10 by longitude).
        let eve = photos(prefix: "eve", count: 15, at: Place.sydney, start: "2026-12-24T08:00:00Z", stepMinutes: 5)
        let morning = photos(prefix: "day", count: 15, at: Place.sydney, start: "2026-12-24T22:00:00Z", stepMinutes: 5)
        let output = try build(library(withLabels(eve + morning, ["christmas_tree"], everyNth: 2)))

        #expect(output.events.count == 1)
        let event = try #require(output.events.first)
        #expect(event.kind == .holiday)
        #expect(event.holiday == Holiday(id: "christmas", year: 2026))
        #expect(event.photoIDs.count == 30)
        #expect(event.places.first?.countryCode == "AU")
        #expect(event.startDay == CivilDate(year: 2026, month: 12, day: 24))
        #expect(event.endDay == CivilDate(year: 2026, month: 12, day: 25))
    }

    @Test func case3_photosWithoutLocationInsideATripJoinIt() throws {
        let located = photos(prefix: "bj", count: 40, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 4 * 60)
        let unlocated = photos(prefix: "chat", count: 40, at: nil, start: "2026-10-03T05:00:00Z", stepMinutes: 30)
        let output = try build(library(located + unlocated))
        let trip = try #require(output.events.first { $0.kind == .trip })
        #expect(trip.photoIDs.count == 80)
        #expect(Set(trip.photoIDs).isSuperset(of: Set(unlocated.map(\.id))))
    }

    @Test func case4_twoMelbourneTripsInOneMonthAreTwoEvents() throws {
        let first = photos(prefix: "m1", count: 20, at: Place.melbourne, start: "2026-03-02T00:00:00Z", stepMinutes: 3 * 60)
        let second = photos(prefix: "m2", count: 20, at: Place.melbourne, start: "2026-03-20T00:00:00Z", stepMinutes: 3 * 60)
        let output = try build(library(first + second))
        let trips = output.events.filter { $0.kind == .trip }
        #expect(trips.count == 2)
        #expect(trips.allSatisfy { $0.places.first?.cityName == "Melbourne" })
        #expect(trips[0].start < trips[1].start)
    }

    @Test func case5_aLongTripOverChristmasAndNewYearStaysOneTrip() throws {
        // 20 December to 5 January in Tokyo, a photo every four hours.
        let tokyo = GeoPoint(latitude: 35.6762, longitude: 139.6503)
        let japan = photos(prefix: "jp", count: 100, at: tokyo, start: "2026-12-20T01:00:00Z", stepMinutes: 4 * 60)
        let output = try build(library(japan))
        #expect(output.events.count == 1)
        let trip = try #require(output.events.first)
        #expect(trip.kind == .trip)
        #expect(trip.holiday == nil)
        #expect(trip.places.first?.countryCode == "JP")
    }

    @Test func case6_aFewScatteredPhotosGiveNoEvent() throws {
        let scattered = photos(prefix: "x", count: 6, at: Place.sydney, start: "2026-04-01T00:00:00Z", stepMinutes: 100)
        #expect(try build(library(scattered)).events.isEmpty)
    }

    @Test func case7_tripDaysAreLocalDays() throws {
        let records = library([
            PhotoRecord(id: "first", takenAt: date("2026-10-01T02:00:00Z"), location: Place.beijing),
            PhotoRecord(id: "last", takenAt: date("2026-10-09T15:50:00Z"), location: Place.beijing),
        ] + photos(prefix: "mid", count: 20, at: Place.beijing, start: "2026-10-02T02:00:00Z", stepMinutes: 8 * 60))
        let trip = try #require(try build(records).events.first { $0.kind == .trip })
        // 15:50 UTC is 23:50 in Beijing, still 9 October there.
        #expect(trip.endDay == CivilDate(year: 2026, month: 10, day: 9))
    }

    @Test func case9_aLibraryWithoutLocationsStillFindsTimeEventsAndHolidays() throws {
        let party = photos(prefix: "party", count: 25, at: nil, start: "2026-07-01T10:00:00Z", stepMinutes: 3)
        let christmas = photos(prefix: "xmas", count: 10, at: nil, start: "2026-12-25T02:00:00Z", stepMinutes: 5)
        let output = try build(party + christmas)
        #expect(output.home == nil)
        #expect(output.homeCountryCode == nil)
        #expect(output.events.map(\.kind) == [.dayEvent, .holiday])
        #expect(output.events.allSatisfy { $0.places.isEmpty && $0.center == nil })
    }

    @Test func case10_emptyAndSinglePhotoLibraries() throws {
        #expect(try build([]).events.isEmpty)
        #expect(try build([]).home == nil)
        let one = [PhotoRecord(id: "only", takenAt: date("2026-01-01T00:00:00Z"), location: Place.sydney)]
        #expect(try build(one).events.isEmpty)
    }

    // MARK: Holidays

    @Test func aTripMostlyInsideAHolidayCarriesIt() throws {
        let tokyo = GeoPoint(latitude: 35.6762, longitude: 139.6503)
        // 24 to 26 December local time, plus a handful on the 27th.
        let during = photos(prefix: "in", count: 30, at: tokyo, start: "2026-12-24T01:00:00Z", stepMinutes: 120)
        let after = photos(prefix: "out", count: 5, at: tokyo, start: "2026-12-27T01:00:00Z", stepMinutes: 60)
        let trip = try #require(try build(library(during + after)).events.first)
        #expect(trip.kind == .trip)
        #expect(trip.holiday == Holiday(id: "christmas", year: 2026))
    }

    @Test func aSmallHolidayGatheringStillCounts() throws {
        let christmas = photos(prefix: "xmas", count: 9, at: Place.sydney, start: "2026-12-25T02:00:00Z", stepMinutes: 5)
        let output = try build(library(christmas))
        #expect(output.events.map(\.kind) == [.holiday])
    }

    @Test func tooFewHolidayPhotosGiveNoEvent() throws {
        let christmas = photos(prefix: "xmas", count: 4, at: Place.sydney, start: "2026-12-25T02:00:00Z", stepMinutes: 5)
        #expect(try build(library(christmas)).events.isEmpty)
    }

    @Test func halloweenNeedsSupportingContent() throws {
        let plain = photos(prefix: "plain", count: 20, at: Place.sydney, start: "2026-10-31T08:00:00Z", stepMinutes: 5)
        let plainEvent = try #require(try build(library(plain)).events.first)
        #expect(plainEvent.kind == .dayEvent)
        #expect(plainEvent.holiday == nil)

        let spooky = withLabels(plain, ["pumpkin"], everyNth: 2)
        let spookyEvent = try #require(try build(library(spooky)).events.first)
        #expect(spookyEvent.kind == .holiday)
        #expect(spookyEvent.holiday == Holiday(id: "halloween", year: 2026))
    }

    @Test func newYearsEveAndNewYearsDayMergeIntoOneEvent() throws {
        let eve = photos(prefix: "eve", count: 10, at: Place.sydney, start: "2026-12-31T11:00:00Z", stepMinutes: 5)
        let day = photos(prefix: "day", count: 10, at: Place.sydney, start: "2027-01-01T01:00:00Z", stepMinutes: 5)
        let output = try build(library(eve + day))
        #expect(output.events.count == 1)
        #expect(output.events.first?.holiday == Holiday(id: "new_year", year: 2027))
        #expect(output.events.first?.photoIDs.count == 20)
    }

    @Test func lunarNewYearIsRecognised() throws {
        // The first day is 17 February 2026.
        let tet = photos(prefix: "tet", count: 20, at: Place.sydney, start: "2026-02-17T01:00:00Z", stepMinutes: 5)
        let event = try #require(try build(library(tet)).events.first)
        #expect(event.holiday == Holiday(id: "lunar_new_year", year: 2026))
    }

    // MARK: Themes, places, scoring

    @Test func aDayEventGetsItsThemeAndPlace() throws {
        let beach = withLabels(photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z"), ["beach"])
        let event = try #require(try build(library(beach)).events.first)
        #expect(event.kind == .dayEvent)
        #expect(event.themes.map(\.theme.id) == ["beach"])
        #expect(event.places.first?.cityName == "Sydney")
        let center = try #require(event.center)
        #expect(Distance.kilometers(from: center, to: Place.bondi) < 0.1)
        #expect(event.startDay == CivilDate(year: 2026, month: 2, day: 14))
    }

    @Test func screenshotsNeverAppearInEvents() throws {
        let beach = photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z")
        let shots = photos(prefix: "shot", count: 30, at: nil, start: "2026-02-14T00:05:00Z", kind: .screenshot)
        let event = try #require(try build(library(beach + shots)).events.first)
        #expect(event.photoIDs.count == 20)
    }

    @Test func aGivenHomeOverridesDetection() throws {
        // With home in Melbourne, the photos in Sydney become the trip.
        let sydneyVisit = photos(prefix: "syd", count: 30, at: Place.sydney, start: "2026-05-01T00:00:00Z", stepMinutes: 3 * 60)
        let output = try build(sydneyVisit, home: Place.melbourne)
        #expect(output.homeCountryCode == "AU")
        #expect(output.events.map(\.kind) == [.trip])
    }

    @Test func worksWithoutAGazetteer() {
        let china = photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
        let output = EventBuilder.build(from: library(china))
        #expect(output.homeCountryCode == nil)
        #expect(output.events.count == 1)
        #expect(output.events.first?.places.isEmpty == true)
    }

    @Test func confidenceRanksTripsAboveHolidaysAboveDayEvents() throws {
        let china = photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
        let christmas = photos(prefix: "xmas", count: 60, at: Place.sydney, start: "2026-12-25T00:00:00Z", stepMinutes: 5)
        let beach = photos(prefix: "beach", count: 60, at: Place.bondi, start: "2026-02-14T00:00:00Z", stepMinutes: 2)
        let events = try build(library(china + christmas + beach)).events
        let trip = try #require(events.first { $0.kind == .trip })
        let holiday = try #require(events.first { $0.kind == .holiday })
        let day = try #require(events.first { $0.kind == .dayEvent })
        #expect(trip.confidence > holiday.confidence)
        #expect(holiday.confidence > day.confidence)
        #expect(events.allSatisfy { (0...1).contains($0.confidence) })
    }

    @Test func aBiggerTripScoresHigherThanASmallOne() throws {
        let big = photos(prefix: "bj", count: 200, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 60)
        let small = photos(prefix: "mel", count: 12, at: Place.melbourne, start: "2026-03-02T00:00:00Z", stepMinutes: 4 * 60)
        let trips = try build(library(big + small)).events.filter { $0.kind == .trip }
        #expect(trips.count == 2)
        let melbourne = try #require(trips.first { $0.places.first?.cityName == "Melbourne" })
        let beijing = try #require(trips.first { $0.places.first?.cityName == "Beijing" })
        #expect(beijing.confidence > melbourne.confidence)
    }

    // MARK: Stability

    @Test func resultDoesNotDependOnInputOrder() throws {
        let records = library(
            photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
            + photos(prefix: "xmas", count: 20, at: Place.sydney, start: "2026-12-25T00:00:00Z", stepMinutes: 5)
            + photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z")
        )
        #expect(try build(records) == build(records.shuffled()))
    }

    @Test func eventsAreOrderedByStart() throws {
        let records = library(
            photos(prefix: "xmas", count: 20, at: Place.sydney, start: "2026-12-25T00:00:00Z", stepMinutes: 5)
            + photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
            + photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z")
        )
        let events = try build(records).events
        #expect(events.map(\.kind) == [.dayEvent, .trip, .holiday])
        #expect(events.map(\.start) == events.map(\.start).sorted())
    }

    @Test func noPhotoBelongsToTwoEvents() throws {
        let records = library(
            photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-12-20T02:00:00Z", stepMinutes: 3 * 60)
            + photos(prefix: "xmas", count: 20, at: Place.sydney, start: "2026-12-31T11:00:00Z", stepMinutes: 5)
            + photos(prefix: "beach", count: 20, at: Place.bondi, start: "2026-02-14T00:00:00Z")
        )
        let ids = try build(records).events.flatMap(\.photoIDs)
        #expect(Set(ids).count == ids.count)
    }

    @Test func fiftyThousandRecordsBuildWithinAFewSeconds() throws {
        let gazetteer = try Self.gazetteer.get()
        // About five years at home, a ten-day trip, then five more years at home.
        var records = photos(prefix: "before", count: 22_500, at: Place.sydney, start: "2015-01-01T00:00:00Z", stepMinutes: 120)
        records += photos(prefix: "trip", count: 5_000, at: Place.beijing, start: "2020-06-01T00:00:00Z", stepMinutes: 3)
        records += photos(prefix: "after", count: 22_500, at: Place.sydney, start: "2020-07-01T00:00:00Z", stepMinutes: 120)
        let clock = ContinuousClock()
        var output: EventBuilder.Output?
        let elapsed = clock.measure { output = EventBuilder.build(from: records, gazetteer: gazetteer) }
        #expect(elapsed < .seconds(8))
        #expect(output?.events.contains { $0.kind == .trip } == true)
    }
}
