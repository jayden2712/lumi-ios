import Foundation

/// Every threshold used by the grouping algorithm.
///
/// The defaults are starting points from docs/04-grouping-and-naming.md and
/// have not been tuned against a real library yet.
public struct GroupingConfig: Sendable, Hashable, Codable {
    /// Side of a map cell used to find home, in kilometres.
    public var homeCellKm: Double = 5
    /// A photo farther than this from home counts as away.
    public var tripMinDistanceKm: Double = 100
    /// Minimum number of distinct local days with photos for a trip.
    public var tripMinDays: Int = 2
    /// A trip ends after this many days without photos.
    public var tripMaxGapDays: Int = 4
    /// A quiet gap longer than this starts a new day event.
    public var eventGapHours: Double = 3
    /// A jump farther than this starts a new day event.
    public var eventJumpKm: Double = 5
    /// Minimum photos for a day event to be proposed.
    public var eventMinPhotos: Int = 15
    /// Minimum photos for a holiday at home to be proposed.
    public var holidayMinPhotos: Int = 8
    /// A cluster smaller than this does not join a holiday event, so a stray
    /// everyday photo during a week-long holiday stays out of the album.
    public var holidayClusterMinPhotos: Int = 3
    /// Share of an event's photos that must carry a theme for it to apply.
    public var themeMinShare: Double = 0.3
    /// Labels below this confidence are ignored.
    public var labelMinConfidence: Double = 0.6
    /// A photo is named after the largest city within this distance.
    public var placeRadiusKm: Double = 30
    /// A trip takes a holiday's name only when more than this share of its
    /// photos were taken during the holiday.
    public var tripHolidayMinShare: Double = 0.5

    public init() {}

    public static let `default` = GroupingConfig()
}
