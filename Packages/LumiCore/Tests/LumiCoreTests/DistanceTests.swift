import Testing
@testable import LumiCore

@Suite struct DistanceTests {
    @Test func samePointIsZero() {
        #expect(Distance.kilometers(from: Place.sydney, to: Place.sydney) == 0)
    }

    @Test func sydneyToMelbourne() {
        let km = Distance.kilometers(from: Place.sydney, to: Place.melbourne)
        #expect(abs(km - 714) < 5)
    }

    @Test func londonToNewYork() {
        let km = Distance.kilometers(from: Place.london, to: Place.newYork)
        #expect(abs(km - 5570) < 20)
    }

    @Test func isSymmetric() {
        let there = Distance.kilometers(from: Place.sydney, to: Place.beijing)
        let back = Distance.kilometers(from: Place.beijing, to: Place.sydney)
        #expect(abs(there - back) < 1e-9)
    }

    @Test func crossesTheDateLine() {
        let west = GeoPoint(latitude: 0, longitude: 179.5)
        let east = GeoPoint(latitude: 0, longitude: -179.5)
        let km = Distance.kilometers(from: west, to: east)
        #expect(abs(km - 111.2) < 1)
    }

    @Test func antipodesAreHalfTheGlobe() {
        let km = Distance.kilometers(
            from: GeoPoint(latitude: 0, longitude: 0),
            to: GeoPoint(latitude: 0, longitude: 180)
        )
        #expect(abs(km - 20_015) < 5)
    }
}
