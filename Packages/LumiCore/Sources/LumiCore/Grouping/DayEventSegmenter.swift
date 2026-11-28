import Foundation

/// Cuts photos into day events: bursts of photos close together in time and place.
public enum DayEventSegmenter {
    /// - Parameters:
    ///   - records: Photos that are not part of a trip.
    ///   - home: When given, each event records how far it is from home.
    ///   - minPhotos: Smaller clusters are dropped. Defaults to `config.eventMinPhotos`.
    public static func segment(
        _ records: [PhotoRecord],
        home: GeoPoint? = nil,
        config: GroupingConfig = .default,
        minPhotos: Int? = nil
    ) -> [PhotoEvent] {
        let threshold = minPhotos ?? config.eventMinPhotos
        let maxGap = config.eventGapHours * 3600
        var events: [PhotoEvent] = []
        var cluster: [PhotoRecord] = []
        var lastLocation: GeoPoint?

        func flush() {
            if cluster.count >= max(1, threshold) {
                events.append(makeEvent(from: cluster, home: home))
            }
            cluster.removeAll(keepingCapacity: true)
            lastLocation = nil
        }

        for record in records.sortedByCapture() {
            if let previous = cluster.last {
                let quiet = record.takenAt.timeIntervalSince(previous.takenAt) > maxGap
                var jumped = false
                if let here = record.location, let there = lastLocation {
                    jumped = Distance.kilometers(from: there, to: here) > config.eventJumpKm
                }
                if quiet || jumped { flush() }
            }
            cluster.append(record)
            if let location = record.location { lastLocation = location }
        }
        flush()
        return events
    }

    private static func makeEvent(from cluster: [PhotoRecord], home: GeoPoint?) -> PhotoEvent {
        let located = cluster.filter { $0.location != nil }
        let days = Set(located.map { LocalDay.dayNumber(for: $0) })
        var distance: Double?
        if let home {
            distance = located.compactMap(\.location).map { Distance.kilometers(from: home, to: $0) }.max()
        }
        return PhotoEvent(
            kind: .dayEvent,
            start: cluster[0].takenAt,
            end: cluster[cluster.count - 1].takenAt,
            photoIDs: cluster.map(\.id),
            dayCount: days.count,
            distanceFromHomeKm: distance
        )
    }
}
