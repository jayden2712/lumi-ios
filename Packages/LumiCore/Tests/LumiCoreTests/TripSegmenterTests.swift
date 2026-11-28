import Foundation
import Testing
@testable import LumiCore

@Suite struct TripSegmenterTests {
    private let home = Place.sydney

    /// A few photos at home before and after the given records.
    private func atHome(around records: [PhotoRecord], before: String, after: String) -> [PhotoRecord] {
        photos(prefix: "home-before", count: 3, at: Place.sydney, start: before)
            + records
            + photos(prefix: "home-after", count: 3, at: Place.sydney, start: after)
    }

    @Test func emptyLibrary() {
        let result = TripSegmenter.segment([], home: home)
        #expect(result.trips.isEmpty)
        #expect(result.remaining.isEmpty)
    }

    @Test func photosAtHomeAreNotATrip() {
        let records = photos(prefix: "h", count: 40, at: Place.sydney, start: "2026-05-01T00:00:00Z", stepMinutes: 24 * 60)
        let result = TripSegmenter.segment(records, home: home)
        #expect(result.trips.isEmpty)
        #expect(result.remaining.count == 40)
    }

    @Test func nineDaysInChinaAcrossThreeCitiesIsOneTrip() throws {
        let china = photos(prefix: "bj", count: 60, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 60)
            + photos(prefix: "xa", count: 60, at: Place.xian, start: "2026-10-04T02:00:00Z", stepMinutes: 60)
            + photos(prefix: "sh", count: 60, at: Place.shanghai, start: "2026-10-07T02:00:00Z", stepMinutes: 60)
        let records = atHome(around: china, before: "2026-09-20T02:00:00Z", after: "2026-10-12T02:00:00Z")
        let result = TripSegmenter.segment(records, home: home)

        #expect(result.trips.count == 1)
        let trip = try #require(result.trips.first)
        #expect(trip.kind == .trip)
        #expect(trip.photoIDs.count == 180)
        #expect(trip.photoIDs.first == "bj-0")
        #expect(trip.photoIDs.last == "sh-59")
        #expect(trip.start == date("2026-10-01T02:00:00Z"))
        #expect(trip.dayCount == 9)
        #expect((trip.distanceFromHomeKm ?? 0) > 7000)
        #expect(result.remaining.count == 6)
    }

    @Test func photosWithoutLocationInsideATripAreAbsorbed() throws {
        let located = photos(prefix: "bj", count: 20, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 6 * 60)
        let unlocated = photos(prefix: "chat", count: 40, at: nil, start: "2026-10-02T05:00:00Z", stepMinutes: 30)
        let records = atHome(around: located + unlocated, before: "2026-09-20T02:00:00Z", after: "2026-10-12T02:00:00Z")
        let result = TripSegmenter.segment(records, home: home)

        let trip = try #require(result.trips.first)
        #expect(trip.photoIDs.count == 60)
        #expect(Set(trip.photoIDs).isSuperset(of: Set(unlocated.map(\.id))))
        #expect(result.remaining.count == 6)
    }

    @Test func photosWithoutLocationAfterTheLastAwayPhotoStayOut() throws {
        let located = photos(prefix: "bj", count: 10, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 6 * 60)
        let later = photos(prefix: "late", count: 5, at: nil, start: "2026-10-05T02:00:00Z")
        let records = atHome(around: located + later, before: "2026-09-20T02:00:00Z", after: "2026-10-12T02:00:00Z")
        let result = TripSegmenter.segment(records, home: home)

        let trip = try #require(result.trips.first)
        #expect(trip.photoIDs.count == 10)
        #expect(result.remaining.map(\.id).filter { $0.hasPrefix("late") }.count == 5)
    }

    @Test func aSingleDayFarAwayIsNotATrip() {
        let dayOut = photos(prefix: "nc", count: 30, at: Place.newcastle, start: "2026-06-06T00:00:00Z")
        let records = atHome(around: dayOut, before: "2026-06-05T02:00:00Z", after: "2026-06-07T02:00:00Z")
        let result = TripSegmenter.segment(records, home: home)
        #expect(result.trips.isEmpty)
        #expect(result.remaining.count == 36)
    }

    @Test func aPlaceInsideTheHomeRadiusIsNotATrip() {
        let nearby = photos(prefix: "bondi", count: 30, at: Place.bondi, start: "2026-06-06T00:00:00Z", stepMinutes: 4 * 60)
        let result = TripSegmenter.segment(nearby, home: home)
        #expect(result.trips.isEmpty)
        #expect(result.remaining.count == 30)
    }

    @Test func twoVisitsSeparatedByHomeAreTwoTrips() {
        let first = photos(prefix: "m1", count: 20, at: Place.melbourne, start: "2026-03-02T00:00:00Z", stepMinutes: 3 * 60)
        let between = photos(prefix: "mid", count: 4, at: Place.sydney, start: "2026-03-10T00:00:00Z")
        let second = photos(prefix: "m2", count: 20, at: Place.melbourne, start: "2026-03-20T00:00:00Z", stepMinutes: 3 * 60)
        let result = TripSegmenter.segment(first + between + second, home: home)
        #expect(result.trips.count == 2)
        #expect(result.trips.map { $0.photoIDs.count } == [20, 20])
        #expect(result.remaining.count == 4)
    }

    @Test func aLongSilenceSplitsATripEvenWithoutHomePhotos() {
        let first = photos(prefix: "m1", count: 20, at: Place.melbourne, start: "2026-03-02T00:00:00Z", stepMinutes: 3 * 60)
        let second = photos(prefix: "m2", count: 20, at: Place.melbourne, start: "2026-03-20T00:00:00Z", stepMinutes: 3 * 60)
        let result = TripSegmenter.segment(first + second, home: home)
        #expect(result.trips.count == 2)
    }

    @Test func aGapShorterThanTheLimitKeepsOneTrip() {
        // Photos on days 1-2, nothing for three days, then days 6-7.
        let first = photos(prefix: "a", count: 10, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 4 * 60)
        let second = photos(prefix: "b", count: 10, at: Place.beijing, start: "2026-10-06T02:00:00Z", stepMinutes: 4 * 60)
        let result = TripSegmenter.segment(first + second, home: home)
        #expect(result.trips.count == 1)
        #expect(result.trips.first?.photoIDs.count == 20)
    }

    @Test func aTripAtTheEndOfTheLibraryIsClosed() {
        let trip = photos(prefix: "bj", count: 30, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
        let result = TripSegmenter.segment(trip, home: home)
        #expect(result.trips.count == 1)
        #expect(result.remaining.isEmpty)
    }

    @Test func minimumDaysComesFromConfig() {
        let twoDays = photos(prefix: "m", count: 10, at: Place.melbourne, start: "2026-03-02T00:00:00Z", stepMinutes: 4 * 60)
        var strict = GroupingConfig()
        strict.tripMinDays = 3
        #expect(TripSegmenter.segment(twoDays, home: home).trips.count == 1)
        #expect(TripSegmenter.segment(twoDays, home: home, config: strict).trips.isEmpty)
    }

    @Test func daysAreCountedInLocalTime() throws {
        // 23:50 and 00:10 Beijing time on consecutive local days, same UTC day.
        let records = [
            PhotoRecord(id: "a", takenAt: date("2026-10-09T15:50:00Z"), location: Place.beijing),
            PhotoRecord(id: "b", takenAt: date("2026-10-09T16:10:00Z"), location: Place.beijing),
        ]
        let trip = try #require(TripSegmenter.segment(records, home: home).trips.first)
        #expect(trip.dayCount == 2)
    }

    @Test func resultDoesNotDependOnInputOrder() {
        let china = photos(prefix: "bj", count: 50, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
            + photos(prefix: "chat", count: 10, at: nil, start: "2026-10-03T02:30:00Z")
        let records = atHome(around: china, before: "2026-09-20T02:00:00Z", after: "2026-10-12T02:00:00Z")
        let forward = TripSegmenter.segment(records, home: home)
        let backward = TripSegmenter.segment(records.reversed(), home: home)
        #expect(forward == backward)
    }

    @Test func everyRecordEndsUpInExactlyOnePlace() {
        let china = photos(prefix: "bj", count: 50, at: Place.beijing, start: "2026-10-01T02:00:00Z", stepMinutes: 3 * 60)
            + photos(prefix: "chat", count: 10, at: nil, start: "2026-10-03T02:30:00Z")
            + photos(prefix: "nc", count: 12, at: Place.newcastle, start: "2026-11-01T00:00:00Z")
        let records = atHome(around: china, before: "2026-09-20T02:00:00Z", after: "2026-10-12T02:00:00Z")
        let result = TripSegmenter.segment(records, home: home)
        let placed = result.trips.flatMap(\.photoIDs) + result.remaining.map(\.id)
        #expect(placed.count == records.count)
        #expect(Set(placed) == Set(records.map(\.id)))
    }
}
