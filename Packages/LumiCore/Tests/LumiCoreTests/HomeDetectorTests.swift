import Foundation
import Testing
@testable import LumiCore

@Suite struct HomeDetectorTests {
    /// One photo at `place` on each of `days` consecutive days.
    private func daily(_ prefix: String, at place: GeoPoint, days: Int, start: String) -> [PhotoRecord] {
        photos(prefix: prefix, count: days, at: place, start: start, stepMinutes: 24 * 60)
    }

    @Test func emptyLibraryHasNoHome() {
        #expect(HomeDetector.detect(in: []) == nil)
        #expect(HomeDetector.candidates(in: []).isEmpty)
    }

    @Test func libraryWithoutLocationsHasNoHome() {
        let records = photos(prefix: "x", count: 50, at: nil, start: "2026-01-01T00:00:00Z")
        #expect(HomeDetector.detect(in: records) == nil)
    }

    @Test func homeIsWhereMostDaysAre() throws {
        let records = daily("home", at: Place.sydney, days: 60, start: "2026-01-01T02:00:00Z")
            + daily("away", at: Place.melbourne, days: 5, start: "2026-03-10T02:00:00Z")
        let home = try #require(HomeDetector.detect(in: records))
        #expect(Distance.kilometers(from: home.center, to: Place.sydney) < 1)
        #expect(home.dayCount == 60)
        #expect(home.photoCount == 60)
    }

    @Test func aBigTripDoesNotOutrankHome() throws {
        // 30 quiet days at home, then 2,000 photos over 9 days in Beijing.
        let records = daily("home", at: Place.sydney, days: 30, start: "2026-01-01T02:00:00Z")
            + photos(prefix: "trip", count: 2000, at: Place.beijing, start: "2026-10-01T00:00:00Z", stepMinutes: 6.4)
        let home = try #require(HomeDetector.detect(in: records))
        #expect(Distance.kilometers(from: home.center, to: Place.sydney) < 1)
    }

    @Test func screenshotsAreIgnored() throws {
        let records = daily("home", at: Place.sydney, days: 10, start: "2026-01-01T02:00:00Z")
            + photos(prefix: "shot", count: 40, at: Place.melbourne, start: "2026-02-01T02:00:00Z", stepMinutes: 24 * 60, kind: .screenshot)
        let home = try #require(HomeDetector.detect(in: records))
        #expect(Distance.kilometers(from: home.center, to: Place.sydney) < 1)
        #expect(HomeDetector.candidates(in: records).count == 1)
    }

    @Test func candidatesAreRankedAndLimited() {
        let records = daily("a", at: Place.sydney, days: 30, start: "2026-01-01T02:00:00Z")
            + daily("b", at: Place.melbourne, days: 20, start: "2026-03-01T02:00:00Z")
            + daily("c", at: Place.beijing, days: 10, start: "2026-05-01T02:00:00Z")
        let all = HomeDetector.candidates(in: records)
        #expect(all.map(\.dayCount) == [30, 20, 10])
        #expect(HomeDetector.candidates(in: records, limit: 2).count == 2)
        #expect(HomeDetector.candidates(in: records, limit: 0).isEmpty)
    }

    @Test func tiesBreakOnPhotoCount() throws {
        let records = daily("few", at: Place.sydney, days: 5, start: "2026-01-01T02:00:00Z")
            + daily("many", at: Place.melbourne, days: 5, start: "2026-02-01T02:00:00Z")
            + photos(prefix: "extra", count: 10, at: Place.melbourne, start: "2026-02-01T03:00:00Z", stepMinutes: 1)
        let home = try #require(HomeDetector.detect(in: records))
        #expect(Distance.kilometers(from: home.center, to: Place.melbourne) < 1)
    }

    @Test func resultDoesNotDependOnInputOrder() {
        let records = daily("a", at: Place.sydney, days: 12, start: "2026-01-01T02:00:00Z")
            + daily("b", at: Place.melbourne, days: 12, start: "2026-03-01T02:00:00Z")
        let forward = HomeDetector.candidates(in: records)
        let backward = HomeDetector.candidates(in: records.reversed())
        #expect(forward.map(\.dayCount) == backward.map(\.dayCount))
        #expect(forward.map(\.photoCount) == backward.map(\.photoCount))
        for (lhs, rhs) in zip(forward, backward) {
            #expect(Distance.kilometers(from: lhs.center, to: rhs.center) < 0.001)
        }
    }

    @Test func cellSizeComesFromConfig() {
        // Two spots about 3 km apart: one cell at 50 km, two cells at 1 km.
        let nearby = GeoPoint(latitude: Place.sydney.latitude + 0.027, longitude: Place.sydney.longitude)
        let records = daily("a", at: Place.sydney, days: 5, start: "2026-01-01T02:00:00Z")
            + daily("b", at: nearby, days: 5, start: "2026-02-01T02:00:00Z")
        var coarse = GroupingConfig()
        coarse.homeCellKm = 50
        var fine = GroupingConfig()
        fine.homeCellKm = 1
        #expect(HomeDetector.candidates(in: records, config: coarse).count == 1)
        #expect(HomeDetector.candidates(in: records, config: fine).count == 2)
    }
}
