import Foundation

/// One content label produced by image classification.
public struct ContentLabel: Sendable, Hashable, Codable {
    public var identifier: String
    /// 0...1
    public var confidence: Double

    public init(identifier: String, confidence: Double) {
        self.identifier = identifier
        self.confidence = confidence
    }
}

/// Everything the grouping algorithm knows about one item in the photo library.
///
/// The core never sees image data. `id` is an opaque string; in the app it is
/// the `PHAsset.localIdentifier`.
public struct PhotoRecord: Sendable, Hashable, Codable, Identifiable {
    public enum Kind: String, Sendable, Hashable, Codable {
        case photo
        case video
        case screenshot
    }

    public var id: String
    public var takenAt: Date
    /// Time zone offset at capture, when known. Used to compute the local day.
    public var utcOffsetSeconds: Int?
    public var location: GeoPoint?
    public var labels: [ContentLabel]
    public var kind: Kind
    public var isFavorite: Bool

    public init(
        id: String,
        takenAt: Date,
        utcOffsetSeconds: Int? = nil,
        location: GeoPoint? = nil,
        labels: [ContentLabel] = [],
        kind: Kind = .photo,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.takenAt = takenAt
        self.utcOffsetSeconds = utcOffsetSeconds
        self.location = location
        self.labels = labels
        self.kind = kind
        self.isFavorite = isFavorite
    }
}
