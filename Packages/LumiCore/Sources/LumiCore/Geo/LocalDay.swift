import Foundation

/// Works out which local calendar day a photo belongs to.
///
/// A photo taken at 23:50 in Beijing and one taken at 00:10 belong to
/// different days there, whatever the time zone of the person's home.
public enum LocalDay {
    static let secondsPerDay = 86_400

    /// Offset from UTC to use for a record: the recorded one, else one derived
    /// from longitude (15 degrees per hour), else `fallbackOffsetSeconds`.
    public static func utcOffsetSeconds(for record: PhotoRecord, fallbackOffsetSeconds: Int = 0) -> Int {
        if let known = record.utcOffsetSeconds { return known }
        if let location = record.location {
            return Int((location.longitude / 15).rounded()) * 3600
        }
        return fallbackOffsetSeconds
    }

    /// Whole local days since 1 January 1970.
    public static func dayNumber(for record: PhotoRecord, fallbackOffsetSeconds: Int = 0) -> Int {
        let offset = utcOffsetSeconds(for: record, fallbackOffsetSeconds: fallbackOffsetSeconds)
        let localSeconds = record.takenAt.timeIntervalSince1970 + Double(offset)
        return Int((localSeconds / Double(secondsPerDay)).rounded(.down))
    }
}
