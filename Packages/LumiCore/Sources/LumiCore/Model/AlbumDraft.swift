import Foundation

/// A proposed album: an event with the name and explanation shown to the user.
public struct AlbumDraft: Sendable, Hashable, Codable {
    /// Identifies the event across scans so re-running the algorithm does not
    /// create duplicates. See "Stability across scans" in docs/04.
    public var stableKey: String
    public var title: String
    /// Why these photos belong together, in the same language as the title.
    public var reason: String
    public var event: PhotoEvent

    public init(stableKey: String, title: String, reason: String, event: PhotoEvent) {
        self.stableKey = stableKey
        self.title = title
        self.reason = reason
        self.event = event
    }
}
