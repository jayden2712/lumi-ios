import Foundation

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
