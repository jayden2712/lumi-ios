import Foundation

/// A city that some of an event's photos were taken in.
public struct EventPlace: Sendable, Hashable, Codable {
    /// GeoNames id.
    public var cityID: Int
    public var cityName: String
    public var countryCode: String
    public var photoCount: Int

    public init(cityID: Int, cityName: String, countryCode: String, photoCount: Int) {
        self.cityID = cityID
        self.cityName = cityName
        self.countryCode = countryCode
        self.photoCount = photoCount
    }
}

/// A group of photos that belong to the same real-world occasion.
public struct PhotoEvent: Sendable, Hashable, Codable {
    public enum Kind: String, Sendable, Hashable, Codable {
        case trip
        case holiday
        case dayEvent
    }

    public var kind: Kind
    /// Capture time of the earliest photo.
    public var start: Date
    /// Capture time of the latest photo.
    public var end: Date
    /// Photo ids in capture order.
    public var photoIDs: [String]
    /// Number of distinct local days with at least one located photo.
    public var dayCount: Int
    /// Farthest any photo in the event is from home, when home is known.
    public var distanceFromHomeKm: Double?
    /// Local calendar day of the first and last photo. Filled in by `EventBuilder`.
    public var startDay: CivilDate?
    public var endDay: CivilDate?
    /// Average position of the located photos. Filled in by `EventBuilder`.
    public var center: GeoPoint?
    /// Cities the photos were taken in, most photos first. Filled in by `EventBuilder`.
    public var places: [EventPlace] = []
    /// The holiday this event coincides with, if any. Filled in by `EventBuilder`.
    public var holiday: Holiday?
    /// Dominant content themes, strongest first. Filled in by `EventBuilder`.
    public var themes: [ThemeMatch] = []
    /// 0...1. Orders proposals and hides weak ones. Filled in by `EventBuilder`.
    public var confidence: Double = 0

    public init(
        kind: Kind,
        start: Date,
        end: Date,
        photoIDs: [String],
        dayCount: Int,
        distanceFromHomeKm: Double? = nil
    ) {
        self.kind = kind
        self.start = start
        self.end = end
        self.photoIDs = photoIDs
        self.dayCount = dayCount
        self.distanceFromHomeKm = distanceFromHomeKm
    }
}

extension Array where Element == PhotoRecord {
    /// Capture order, with ids breaking ties so results never depend on input order.
    func sortedByCapture() -> [PhotoRecord] {
        sorted { lhs, rhs in
            lhs.takenAt != rhs.takenAt ? lhs.takenAt < rhs.takenAt : lhs.id < rhs.id
        }
    }
}
