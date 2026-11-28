import Foundation
import Testing
@testable import LumiCore

@Suite struct LocalDayTests {
    @Test func recordedOffsetWins() {
        let record = PhotoRecord(id: "a", takenAt: date("2026-10-03T00:00:00Z"), utcOffsetSeconds: 3600, location: Place.beijing)
        #expect(LocalDay.utcOffsetSeconds(for: record) == 3600)
    }

    @Test func offsetIsDerivedFromLongitude() {
        let beijing = PhotoRecord(id: "a", takenAt: date("2026-10-03T00:00:00Z"), location: Place.beijing)
        let newYork = PhotoRecord(id: "b", takenAt: date("2026-10-03T00:00:00Z"), location: Place.newYork)
        #expect(LocalDay.utcOffsetSeconds(for: beijing) == 8 * 3600)
        #expect(LocalDay.utcOffsetSeconds(for: newYork) == -5 * 3600)
    }

    @Test func fallbackIsUsedWithoutLocation() {
        let record = PhotoRecord(id: "a", takenAt: date("2026-10-03T00:00:00Z"))
        #expect(LocalDay.utcOffsetSeconds(for: record, fallbackOffsetSeconds: 36_000) == 36_000)
    }

    @Test func lateEveningInBeijingStaysOnThatLocalDay() {
        // 23:50 on 9 October in Beijing is 15:50 UTC; 00:10 on 10 October is 16:10 UTC.
        let evening = PhotoRecord(id: "a", takenAt: date("2026-10-09T15:50:00Z"), location: Place.beijing)
        let afterMidnight = PhotoRecord(id: "b", takenAt: date("2026-10-09T16:10:00Z"), location: Place.beijing)
        #expect(LocalDay.dayNumber(for: afterMidnight) == LocalDay.dayNumber(for: evening) + 1)
    }

    @Test func sameInstantCanBeDifferentDaysInDifferentPlaces() {
        let instant = date("2026-10-09T20:00:00Z")
        let inBeijing = PhotoRecord(id: "a", takenAt: instant, location: Place.beijing)
        let inNewYork = PhotoRecord(id: "b", takenAt: instant, location: Place.newYork)
        #expect(LocalDay.dayNumber(for: inBeijing) == LocalDay.dayNumber(for: inNewYork) + 1)
    }

    @Test func datesBefore1970RoundDown() {
        let record = PhotoRecord(id: "a", takenAt: date("1969-12-31T23:00:00Z"), utcOffsetSeconds: 0)
        #expect(LocalDay.dayNumber(for: record) == -1)
    }
}
