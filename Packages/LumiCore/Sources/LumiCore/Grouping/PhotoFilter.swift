import Foundation

public enum PhotoFilter {
    /// Records that take part in event grouping. Screenshots are left out.
    public static func eligible(_ records: [PhotoRecord]) -> [PhotoRecord] {
        records.filter { $0.kind != .screenshot }
    }
}
