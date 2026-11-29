import Foundation

/// A populated place from the bundled GeoNames table.
public struct City: Sendable, Hashable, Codable, Identifiable {
    /// GeoNames id.
    public var id: Int
    public var name: String
    /// ISO 3166-1 alpha-2, for example "AU".
    public var countryCode: String
    /// GeoNames first-level administrative code (state or province). May be empty.
    public var admin1Code: String
    public var location: GeoPoint
    public var population: Int

    public init(id: Int, name: String, countryCode: String, admin1Code: String, location: GeoPoint, population: Int) {
        self.id = id
        self.name = name
        self.countryCode = countryCode
        self.admin1Code = admin1Code
        self.location = location
        self.population = population
    }
}

/// A city together with its distance from a query point.
public struct CityMatch: Sendable, Hashable {
    public var city: City
    public var distanceKm: Double
}

/// Turns coordinates into place names without the network.
///
/// Cities are bucketed into one-degree cells so a lookup only measures the
/// distance to cities near the query point.
public struct Gazetteer: Sendable {
    public enum LoadError: Error, Equatable {
        case resourceMissing
        case malformedLine(Int)
    }

    private struct Cell: Hashable {
        var latitude: Int
        var longitude: Int
    }

    public let cities: [City]
    private let index: [Cell: [Int]]

    public init(cities: [City]) {
        self.cities = cities
        var index: [Cell: [Int]] = [:]
        for (position, city) in cities.enumerated() {
            index[Self.cell(for: city.location), default: []].append(position)
        }
        self.index = index
    }

    /// Parses the table written by tools/build_cities.py: tab-separated
    /// id, name, country code, admin1 code, latitude, longitude, population.
    public init(tsv: String) throws {
        var cities: [City] = []
        var lineNumber = 0
        for line in tsv.split(separator: "\n", omittingEmptySubsequences: false) {
            lineNumber += 1
            if line.isEmpty { continue }
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard fields.count == 7,
                  let id = Int(fields[0]),
                  let latitude = Double(fields[4]),
                  let longitude = Double(fields[5]),
                  let population = Int(fields[6])
            else { throw LoadError.malformedLine(lineNumber) }
            cities.append(City(
                id: id,
                name: String(fields[1]),
                countryCode: String(fields[2]),
                admin1Code: String(fields[3]),
                location: GeoPoint(latitude: latitude, longitude: longitude),
                population: population
            ))
        }
        self.init(cities: cities)
    }

    /// Loads the GeoNames table bundled with the package.
    public static func loadBundled() throws -> Gazetteer {
        guard let url = Bundle.module.url(forResource: "cities", withExtension: "tsv") else {
            throw LoadError.resourceMissing
        }
        return try Gazetteer(tsv: String(contentsOf: url, encoding: .utf8))
    }

    /// Cities within `radiusKm` of a point, nearest first. Ties go to the
    /// larger city, then the lower id.
    public func cities(near point: GeoPoint, withinKm radiusKm: Double) -> [CityMatch] {
        guard radiusKm >= 0 else { return [] }
        var matches: [CityMatch] = []
        for cell in Self.cells(around: point, radiusKm: radiusKm) {
            for position in index[cell] ?? [] {
                let city = cities[position]
                let distance = Distance.kilometers(from: point, to: city.location)
                if distance <= radiusKm { matches.append(CityMatch(city: city, distanceKm: distance)) }
            }
        }
        return matches.sorted { lhs, rhs in
            if lhs.distanceKm != rhs.distanceKm { return lhs.distanceKm < rhs.distanceKm }
            if lhs.city.population != rhs.city.population { return lhs.city.population > rhs.city.population }
            return lhs.city.id < rhs.city.id
        }
    }

    /// The closest city within `radiusKm`, or nil when there is none.
    public func nearestCity(to point: GeoPoint, withinKm radiusKm: Double = 50) -> City? {
        cities(near: point, withinKm: radiusKm).first?.city
    }

    /// The most populous city within `radiusKm`. Useful for naming, where
    /// "Sydney" reads better than the nearest suburb.
    public func largestCity(near point: GeoPoint, withinKm radiusKm: Double = 50) -> City? {
        cities(near: point, withinKm: radiusKm).max { lhs, rhs in
            if lhs.city.population != rhs.city.population { return lhs.city.population < rhs.city.population }
            if lhs.distanceKm != rhs.distanceKm { return lhs.distanceKm > rhs.distanceKm }
            return lhs.city.id > rhs.city.id
        }?.city
    }

    private static func cell(for point: GeoPoint) -> Cell {
        Cell(
            latitude: Int(point.latitude.rounded(.down)),
            longitude: wrap(Int(point.longitude.rounded(.down)))
        )
    }

    /// Maps any whole-degree longitude into -180...179.
    private static func wrap(_ longitude: Int) -> Int {
        let shifted = (longitude + 180) % 360
        return (shifted < 0 ? shifted + 360 : shifted) - 180
    }

    /// Every cell that could hold a point within `radiusKm` of `point`.
    private static func cells(around point: GeoPoint, radiusKm: Double) -> Set<Cell> {
        let latSpan = radiusKm / GridCell.kmPerDegreeLatitude
        let minLat = max(-90, point.latitude - latSpan)
        let maxLat = min(90, point.latitude + latSpan)
        // Longitude degrees shrink toward the poles; size the span for the
        // latitude in range that is farthest from the equator.
        let extremeLat = max(abs(minLat), abs(maxLat))
        let shrink = cos(extremeLat * .pi / 180)
        let lonSpan = shrink > 0.01 ? min(180, latSpan / shrink) : 180

        let latRange = Int(minLat.rounded(.down))...Int(maxLat.rounded(.down))
        var cells: Set<Cell> = []
        if lonSpan >= 180 {
            for lat in latRange { for lon in -180..<180 { cells.insert(Cell(latitude: lat, longitude: lon)) } }
            return cells
        }
        let lonRange = Int((point.longitude - lonSpan).rounded(.down))...Int((point.longitude + lonSpan).rounded(.down))
        for lat in latRange {
            for lon in lonRange { cells.insert(Cell(latitude: lat, longitude: wrap(lon))) }
        }
        return cells
    }
}
