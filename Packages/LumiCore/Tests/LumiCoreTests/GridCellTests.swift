import Testing
@testable import LumiCore

@Suite struct GridCellTests {
    @Test func nearbyPointsShareACell() {
        let a = GridCell(containing: GeoPoint(latitude: -33.8700, longitude: 151.2100), sizeKm: 5)
        let b = GridCell(containing: GeoPoint(latitude: -33.8710, longitude: 151.2110), sizeKm: 5)
        #expect(a == b)
    }

    @Test func distantPointsDoNot() {
        let a = GridCell(containing: Place.sydney, sizeKm: 5)
        let b = GridCell(containing: Place.melbourne, sizeKm: 5)
        #expect(a != b)
    }

    @Test func cellsAreAboutTheRequestedWidthAwayFromTheEquator() {
        // Walk east along a line of latitude through London and measure how far
        // apart the first two cell boundaries are.
        let latitude = 51.5
        var boundaries: [Double] = []
        var previous = GridCell(containing: GeoPoint(latitude: latitude, longitude: 0), sizeKm: 5)
        var longitude = 0.0
        while boundaries.count < 2 {
            longitude += 0.0005
            let cell = GridCell(containing: GeoPoint(latitude: latitude, longitude: longitude), sizeKm: 5)
            if cell != previous {
                boundaries.append(longitude)
                previous = cell
            }
        }
        let width = Distance.kilometers(
            from: GeoPoint(latitude: latitude, longitude: boundaries[0]),
            to: GeoPoint(latitude: latitude, longitude: boundaries[1])
        )
        #expect(abs(width - 5) < 0.3)
    }

    @Test func handlesNegativeCoordinatesAndPoles() {
        let south = GridCell(containing: GeoPoint(latitude: -0.001, longitude: -0.001), sizeKm: 5)
        let north = GridCell(containing: GeoPoint(latitude: 0.001, longitude: 0.001), sizeKm: 5)
        #expect(south != north)
        _ = GridCell(containing: GeoPoint(latitude: 90, longitude: 0), sizeKm: 5)
        _ = GridCell(containing: GeoPoint(latitude: -90, longitude: 180), sizeKm: 5)
    }
}
