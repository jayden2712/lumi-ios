import Foundation

/// Finds trips: runs of photos taken far from home over several days.
public enum TripSegmenter {
    public struct Result: Sendable, Hashable {
        public var trips: [PhotoEvent]
        /// Everything not in a trip, in capture order, for day-event grouping.
        public var remaining: [PhotoRecord]
    }

    /// A trip being assembled while walking the library.
    private struct OpenTrip {
        var records: [PhotoRecord] = []
        /// Photos without a location seen since the last away photo. They join
        /// the trip only if another away photo follows.
        var pending: [PhotoRecord] = []
        var lastAwayAt: Date
        var awayDays: Set<Int> = []
        var maxDistanceKm = 0.0
    }

    public static func segment(
        _ records: [PhotoRecord],
        home: GeoPoint,
        config: GroupingConfig = .default
    ) -> Result {
        var trips: [PhotoEvent] = []
        var remaining: [PhotoRecord] = []
        var open: OpenTrip?
        let maxGap = Double(config.tripMaxGapDays) * 86_400

        func close() {
            guard let trip = open else { return }
            open = nil
            remaining.append(contentsOf: trip.pending)
            if trip.awayDays.count >= config.tripMinDays {
                trips.append(makeEvent(from: trip))
            } else {
                remaining.append(contentsOf: trip.records)
            }
        }

        for record in records.sortedByCapture() {
            guard let location = record.location else {
                if open != nil { open?.pending.append(record) } else { remaining.append(record) }
                continue
            }
            let distance = Distance.kilometers(from: home, to: location)
            guard distance > config.tripMinDistanceKm else {
                close()
                remaining.append(record)
                continue
            }
            if let trip = open, record.takenAt.timeIntervalSince(trip.lastAwayAt) > maxGap {
                close()
            }
            var trip = open ?? OpenTrip(lastAwayAt: record.takenAt)
            trip.records.append(contentsOf: trip.pending)
            trip.pending.removeAll()
            trip.records.append(record)
            trip.lastAwayAt = record.takenAt
            trip.awayDays.insert(LocalDay.dayNumber(for: record))
            trip.maxDistanceKm = max(trip.maxDistanceKm, distance)
            open = trip
        }
        close()

        return Result(trips: trips, remaining: remaining.sortedByCapture())
    }

    private static func makeEvent(from trip: OpenTrip) -> PhotoEvent {
        // `records` is non-empty and already in capture order.
        PhotoEvent(
            kind: .trip,
            start: trip.records[0].takenAt,
            end: trip.records[trip.records.count - 1].takenAt,
            photoIDs: trip.records.map(\.id),
            dayCount: trip.awayDays.count,
            distanceFromHomeKm: trip.maxDistanceKm
        )
    }
}
