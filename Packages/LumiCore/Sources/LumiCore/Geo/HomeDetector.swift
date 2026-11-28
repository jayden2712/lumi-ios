import Foundation

/// A place that might be the person's home.
public struct HomeCandidate: Sendable, Hashable, Codable {
    /// Average position of the photos in the cell.
    public var center: GeoPoint
    /// Number of distinct local days with at least one photo here.
    public var dayCount: Int
    public var photoCount: Int

    public init(center: GeoPoint, dayCount: Int, photoCount: Int) {
        self.center = center
        self.dayCount = dayCount
        self.photoCount = photoCount
    }
}

/// Guesses where home is: the map cell with photos on the most distinct days.
///
/// Counting days instead of photos keeps a holiday with thousands of photos
/// from outranking the place the person lives.
public enum HomeDetector {
    private struct Tally {
        var days: Set<Int> = []
        var photoCount = 0
        var latitudeSum = 0.0
        var longitudeSum = 0.0
    }

    /// Candidates ordered from most to least likely.
    public static func candidates(
        in records: [PhotoRecord],
        config: GroupingConfig = .default,
        limit: Int = 5
    ) -> [HomeCandidate] {
        var tallies: [GridCell: Tally] = [:]
        for record in records where record.kind != .screenshot {
            guard let location = record.location else { continue }
            let cell = GridCell(containing: location, sizeKm: config.homeCellKm)
            tallies[cell, default: Tally()].days.insert(LocalDay.dayNumber(for: record))
            tallies[cell]?.photoCount += 1
            tallies[cell]?.latitudeSum += location.latitude
            tallies[cell]?.longitudeSum += location.longitude
        }

        let ranked = tallies.sorted { lhs, rhs in
            if lhs.value.days.count != rhs.value.days.count {
                return lhs.value.days.count > rhs.value.days.count
            }
            if lhs.value.photoCount != rhs.value.photoCount {
                return lhs.value.photoCount > rhs.value.photoCount
            }
            return lhs.key < rhs.key
        }

        return ranked.prefix(max(0, limit)).map { _, tally in
            let count = Double(tally.photoCount)
            return HomeCandidate(
                center: GeoPoint(latitude: tally.latitudeSum / count, longitude: tally.longitudeSum / count),
                dayCount: tally.days.count,
                photoCount: tally.photoCount
            )
        }
    }

    /// The most likely home, or nil when no photo has a location.
    public static func detect(in records: [PhotoRecord], config: GroupingConfig = .default) -> HomeCandidate? {
        candidates(in: records, config: config, limit: 1).first
    }
}
