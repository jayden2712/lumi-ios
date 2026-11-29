import Foundation
import Testing
@testable import LumiCore

@Suite struct GazetteerTests {
    private func city(_ id: Int, _ name: String, _ country: String, _ lat: Double, _ lon: Double, _ population: Int) -> City {
        City(id: id, name: name, countryCode: country, admin1Code: "", location: GeoPoint(latitude: lat, longitude: lon), population: population)
    }

    private var small: Gazetteer {
        Gazetteer(cities: [
            city(1, "Sydney", "AU", -33.86785, 151.20732, 5_000_000),
            city(2, "Parramatta", "AU", -33.81667, 151.0, 30_000),
            city(3, "Melbourne", "AU", -37.814, 144.96332, 5_000_000),
            city(4, "Suva", "FJ", -18.14161, 178.44149, 90_000),
            city(5, "Nuku'alofa", "TO", -21.13938, -175.2018, 22_000),
            city(6, "Longyearbyen", "SJ", 78.22334, 15.64689, 2_000),
        ])
    }

    @Test func emptyGazetteerFindsNothing() {
        let empty = Gazetteer(cities: [])
        #expect(empty.nearestCity(to: Place.sydney) == nil)
        #expect(empty.cities(near: Place.sydney, withinKm: 1000).isEmpty)
    }

    @Test func findsTheNearestCity() {
        #expect(small.nearestCity(to: Place.sydney)?.name == "Sydney")
        #expect(small.nearestCity(to: GeoPoint(latitude: -33.82, longitude: 151.01))?.name == "Parramatta")
    }

    @Test func respectsTheRadius() {
        let midOcean = GeoPoint(latitude: -40, longitude: 160)
        #expect(small.nearestCity(to: midOcean) == nil)
        #expect(small.nearestCity(to: midOcean, withinKm: 1500)?.name == "Sydney")
        #expect(small.cities(near: Place.sydney, withinKm: -1).isEmpty)
    }

    @Test func listsCitiesNearestFirstWithDistances() {
        let matches = small.cities(near: Place.sydney, withinKm: 1000)
        #expect(matches.map(\.city.name) == ["Sydney", "Parramatta", "Melbourne"])
        #expect(matches[0].distanceKm < 1)
        #expect(abs(matches[2].distanceKm - 714) < 5)
    }

    @Test func largestCityPrefersPopulationOverDistance() {
        let nearParramatta = GeoPoint(latitude: -33.82, longitude: 151.01)
        #expect(small.nearestCity(to: nearParramatta)?.name == "Parramatta")
        #expect(small.largestCity(near: nearParramatta)?.name == "Sydney")
        #expect(small.largestCity(near: GeoPoint(latitude: -40, longitude: 160)) == nil)
    }

    @Test func searchesAcrossTheDateLine() {
        // 179.9 E and 175.2 W are on opposite sides of the antimeridian.
        let eastOfFiji = GeoPoint(latitude: -20, longitude: -179.5)
        let names = small.cities(near: eastOfFiji, withinKm: 600).map(\.city.name)
        #expect(names == ["Suva", "Nuku'alofa"])
    }

    @Test func worksNearThePoles() {
        let nearPole = GeoPoint(latitude: 89.5, longitude: -120)
        #expect(small.nearestCity(to: nearPole, withinKm: 1500)?.name == "Longyearbyen")
        #expect(small.nearestCity(to: GeoPoint(latitude: -90, longitude: 0), withinKm: 100) == nil)
    }

    @Test func tiesGoToTheLargerCityThenTheLowerId() {
        let gazetteer = Gazetteer(cities: [
            city(9, "Small", "AU", -33.0, 151.0, 10),
            city(8, "Big", "AU", -33.0, 151.0, 1000),
            city(7, "AlsoBig", "AU", -33.0, 151.0, 1000),
        ])
        let names = gazetteer.cities(near: GeoPoint(latitude: -33.0, longitude: 151.0), withinKm: 1).map(\.city.name)
        #expect(names == ["AlsoBig", "Big", "Small"])
    }

    @Test func agreesWithABruteForceSearch() {
        var generator = SystemRandomNumberGenerator()
        var cities: [City] = []
        for id in 0..<400 {
            cities.append(city(id, "c\(id)", "XX",
                               Double.random(in: -89...89, using: &generator),
                               Double.random(in: -180..<180, using: &generator), id))
        }
        let gazetteer = Gazetteer(cities: cities)
        for _ in 0..<200 {
            let point = GeoPoint(latitude: Double.random(in: -90...90, using: &generator),
                                 longitude: Double.random(in: -180..<180, using: &generator))
            let radius = Double.random(in: 10...3000, using: &generator)
            let expected = Set(cities.filter { Distance.kilometers(from: point, to: $0.location) <= radius }.map(\.id))
            let actual = Set(gazetteer.cities(near: point, withinKm: radius).map(\.city.id))
            #expect(actual == expected, "point \(point) radius \(radius)")
        }
    }

    @Test func parsesTheTableFormat() throws {
        let tsv = "2147714\tSydney\tAU\t02\t-33.86785\t151.20732\t5638830\n1816670\tBeijing\tCN\t22\t39.90750\t116.39723\t18960744\n"
        let gazetteer = try Gazetteer(tsv: tsv)
        #expect(gazetteer.cities.count == 2)
        #expect(gazetteer.cities[0] == City(id: 2_147_714, name: "Sydney", countryCode: "AU", admin1Code: "02",
                                            location: GeoPoint(latitude: -33.86785, longitude: 151.20732), population: 5_638_830))
    }

    @Test func acceptsAnEmptyAdminCodeAndBlankLines() throws {
        let gazetteer = try Gazetteer(tsv: "\n1\tNowhere\tXX\t\t1.0\t2.0\t0\n\n")
        #expect(gazetteer.cities.count == 1)
        #expect(gazetteer.cities[0].admin1Code == "")
    }

    @Test func rejectsMalformedLines() {
        #expect(throws: Gazetteer.LoadError.malformedLine(2)) {
            try Gazetteer(tsv: "1\tA\tXX\t\t1.0\t2.0\t0\n2\tB\tXX\t\tnot-a-number\t2.0\t0\n")
        }
        #expect(throws: Gazetteer.LoadError.malformedLine(1)) {
            try Gazetteer(tsv: "1\tA\tXX\t1.0\t2.0\t0\n")
        }
    }
}

@Suite struct BundledGazetteerTests {
    private static let bundled = Result { try Gazetteer.loadBundled() }

    @Test func loadsTheBundledTable() throws {
        let gazetteer = try Self.bundled.get()
        #expect(gazetteer.cities.count > 30_000)
        #expect(Set(gazetteer.cities.map(\.id)).count == gazetteer.cities.count)
    }

    @Test func everyRowIsPlausible() throws {
        for city in try Self.bundled.get().cities {
            #expect(!city.name.isEmpty)
            #expect(city.countryCode.count == 2, "\(city.id)")
            #expect((-90...90).contains(city.location.latitude))
            #expect((-180...180).contains(city.location.longitude))
            #expect(city.population >= 0)
        }
    }

    @Test(arguments: [
        ("Sydney", "AU", -33.8688, 151.2093),
        ("Melbourne", "AU", -37.8136, 144.9631),
        ("Beijing", "CN", 39.9042, 116.4074),
        ("Shanghai", "CN", 31.2304, 121.4737),
        ("Tokyo", "JP", 35.6762, 139.6503),
        ("Hanoi", "VN", 21.0278, 105.8342),
        ("Ho Chi Minh City", "VN", 10.8231, 106.6297),
        ("London", "GB", 51.5074, -0.1278),
        ("New York City", "US", 40.7128, -74.0060),
    ])
    func namesMajorCities(name: String, country: String, latitude: Double, longitude: Double) throws {
        let city = try #require(try Self.bundled.get().largestCity(near: GeoPoint(latitude: latitude, longitude: longitude), withinKm: 25))
        #expect(city.name == name)
        #expect(city.countryCode == country)
    }

    @Test func theOpenOceanHasNoCity() throws {
        let pointNemo = GeoPoint(latitude: -48.8767, longitude: -123.3933)
        #expect(try Self.bundled.get().nearestCity(to: pointNemo, withinKm: 500) == nil)
    }

    @Test func fiftyThousandLookupsAreFast() throws {
        let gazetteer = try Self.bundled.get()
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for index in 0..<50_000 {
                let point = GeoPoint(latitude: Double(index % 120) - 60 + 0.37, longitude: Double(index % 360) - 180 + 0.61)
                _ = gazetteer.nearestCity(to: point)
            }
        }
        #expect(elapsed < .seconds(10))
    }
}
