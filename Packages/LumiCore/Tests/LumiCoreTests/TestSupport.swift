import Foundation
@testable import LumiCore

enum Place {
    static let sydney = GeoPoint(latitude: -33.8688, longitude: 151.2093)
    static let melbourne = GeoPoint(latitude: -37.8136, longitude: 144.9631)
    static let beijing = GeoPoint(latitude: 39.9042, longitude: 116.4074)
    static let london = GeoPoint(latitude: 51.5074, longitude: -0.1278)
    static let newYork = GeoPoint(latitude: 40.7128, longitude: -74.0060)
}

/// Parses an ISO 8601 instant such as "2026-10-03T08:15:00Z".
func date(_ iso: String) -> Date {
    guard let value = ISO8601DateFormatter().date(from: iso) else {
        fatalError("Bad test date: \(iso)")
    }
    return value
}

/// `count` photos at one place, one every `stepMinutes`, starting at `start`.
func photos(
    prefix: String,
    count: Int,
    at location: GeoPoint?,
    start: String,
    stepMinutes: Double = 10,
    kind: PhotoRecord.Kind = .photo
) -> [PhotoRecord] {
    let first = date(start)
    return (0..<count).map { index in
        PhotoRecord(
            id: "\(prefix)-\(index)",
            takenAt: first.addingTimeInterval(Double(index) * stepMinutes * 60),
            location: location,
            kind: kind
        )
    }
}

extension Place {
    static let shanghai = GeoPoint(latitude: 31.2304, longitude: 121.4737)
    static let xian = GeoPoint(latitude: 34.3416, longitude: 108.9398)
    /// About 150 km north of Sydney.
    static let newcastle = GeoPoint(latitude: -32.9283, longitude: 151.7817)
    /// About 7 km east of central Sydney.
    static let bondi = GeoPoint(latitude: -33.8908, longitude: 151.2743)
}
