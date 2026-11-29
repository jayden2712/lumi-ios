import Foundation

/// Runs the whole grouping pipeline: filter, find home, cut trips, cut day
/// events, tag holidays, find themes, resolve places and score.
///
/// The result is a pure function of its inputs: the same library always
/// produces the same events, whatever order the records arrive in.
public enum EventBuilder {
    public struct Output: Sendable, Hashable {
        /// Events in order of their first photo.
        public var events: [PhotoEvent]
        /// The home that was used, given or detected. Nil when unknown.
        public var home: GeoPoint?
        /// Country of the largest city near home, when a gazetteer was supplied.
        public var homeCountryCode: String?
    }

    public static func build(
        from records: [PhotoRecord],
        home: GeoPoint? = nil,
        gazetteer: Gazetteer? = nil,
        calendar: HolidayCalendar = .standard,
        taxonomy: LabelTaxonomy = .provisional,
        config: GroupingConfig = .default
    ) -> Output {
        let eligible = PhotoFilter.eligible(records)
        let home = home ?? HomeDetector.detect(in: eligible, config: config)?.center
        var context = Context(
            recordsByID: Dictionary(eligible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }),
            home: home,
            homeOffsetSeconds: home.map { Int(($0.longitude / 15).rounded()) * 3600 } ?? 0,
            gazetteer: gazetteer,
            calendar: calendar,
            taxonomy: taxonomy,
            config: config
        )

        var trips: [PhotoEvent] = []
        var remaining = eligible
        if let home {
            let split = TripSegmenter.segment(eligible, home: home, config: config)
            trips = split.trips
            remaining = split.remaining
        }
        let clusters = DayEventSegmenter.segment(remaining, home: home, config: config, minPhotos: 1)

        var events = trips.map { context.enrich($0) }
        events += context.holidayAndDayEvents(from: clusters).map { context.enrich($0) }
        events.sort { lhs, rhs in
            lhs.start != rhs.start ? lhs.start < rhs.start : (lhs.photoIDs.first ?? "") < (rhs.photoIDs.first ?? "")
        }

        var homeCountry: String?
        if let home, let gazetteer {
            homeCountry = gazetteer.largestCity(near: home, withinKm: config.placeRadiusKm)?.countryCode
                ?? gazetteer.nearestCity(to: home, withinKm: 100)?.countryCode
        }
        return Output(events: events, home: home, homeCountryCode: homeCountry)
    }

    /// State shared by the steps of one run.
    private struct Context {
        let recordsByID: [String: PhotoRecord]
        let home: GeoPoint?
        let homeOffsetSeconds: Int
        let gazetteer: Gazetteer?
        let calendar: HolidayCalendar
        let taxonomy: LabelTaxonomy
        let config: GroupingConfig
        /// City lookups keyed by coordinates rounded to about one kilometre.
        var cityCache: [GeoPoint: City?] = [:]

        func records(of event: PhotoEvent) -> [PhotoRecord] {
            event.photoIDs.compactMap { recordsByID[$0] }
        }

        func localDay(_ record: PhotoRecord) -> Int {
            LocalDay.dayNumber(for: record, fallbackOffsetSeconds: homeOffsetSeconds)
        }

        // MARK: Holidays

        /// The holiday most of the given photos fall on, with the share of
        /// photos taken during it. Content requirements are enforced here.
        func dominantHoliday(of records: [PhotoRecord]) -> (holiday: Holiday, share: Double)? {
            guard !records.isEmpty else { return nil }
            var counts: [Holiday: Int] = [:]
            for record in records {
                for holiday in calendar.holidays(on: CivilDate(dayNumber: localDay(record))) {
                    counts[holiday, default: 0] += 1
                }
            }
            let ranked = counts.sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return (lhs.key.id, lhs.key.year) < (rhs.key.id, rhs.key.year)
            }
            for (holiday, count) in ranked {
                guard let definition = calendar.definition(for: holiday.id) else { continue }
                if definition.requiresContent {
                    let support = ThemeResolver.share(of: records, withAnyOf: definition.supportingLabels, config: config)
                    if support < config.themeMinShare { continue }
                }
                return (holiday, Double(count) / Double(records.count))
            }
            return nil
        }

        /// Turns raw clusters into holiday events and day events. Clusters of
        /// the same holiday are merged; everything is then held to its
        /// minimum photo count.
        func holidayAndDayEvents(from clusters: [PhotoEvent]) -> [PhotoEvent] {
            var byHoliday: [Holiday: [PhotoEvent]] = [:]
            var result: [PhotoEvent] = []
            for cluster in clusters {
                if cluster.photoIDs.count >= config.holidayClusterMinPhotos,
                   let match = dominantHoliday(of: records(of: cluster)), match.share > 0.5 {
                    byHoliday[match.holiday, default: []].append(cluster)
                } else if cluster.photoIDs.count >= config.eventMinPhotos {
                    result.append(cluster)
                }
            }
            for (holiday, parts) in byHoliday {
                let merged = merge(parts, holiday: holiday)
                if merged.photoIDs.count >= config.holidayMinPhotos { result.append(merged) }
            }
            return result
        }

        private func merge(_ parts: [PhotoEvent], holiday: Holiday) -> PhotoEvent {
            let all = parts.flatMap { records(of: $0) }.sortedByCapture()
            let located = all.filter { $0.location != nil }
            var distance: Double?
            if let home {
                distance = located.compactMap(\.location).map { Distance.kilometers(from: home, to: $0) }.max()
            }
            var event = PhotoEvent(
                kind: .holiday,
                start: all[0].takenAt,
                end: all[all.count - 1].takenAt,
                photoIDs: all.map(\.id),
                dayCount: Set(located.map { localDay($0) }).count,
                distanceFromHomeKm: distance
            )
            event.holiday = holiday
            return event
        }

        // MARK: Enrichment

        mutating func enrich(_ event: PhotoEvent) -> PhotoEvent {
            var event = event
            let records = records(of: event)
            guard let first = records.first, let last = records.last else { return event }

            event.startDay = CivilDate(dayNumber: localDay(first))
            event.endDay = CivilDate(dayNumber: localDay(last))

            let locations = records.compactMap(\.location)
            if !locations.isEmpty {
                event.center = GeoPoint(
                    latitude: locations.map(\.latitude).reduce(0, +) / Double(locations.count),
                    longitude: locations.map(\.longitude).reduce(0, +) / Double(locations.count)
                )
            }
            event.places = places(for: locations)
            event.themes = ThemeResolver.themes(for: records, taxonomy: taxonomy, config: config)

            if event.kind == .trip,
               let match = dominantHoliday(of: records),
               match.share > config.tripHolidayMinShare {
                event.holiday = match.holiday
            }
            event.confidence = confidence(of: event, records: records)
            return event
        }

        private mutating func places(for locations: [GeoPoint]) -> [EventPlace] {
            guard let gazetteer else { return [] }
            var counts: [Int: (city: City, count: Int)] = [:]
            for location in locations {
                let key = GeoPoint(
                    latitude: (location.latitude * 100).rounded() / 100,
                    longitude: (location.longitude * 100).rounded() / 100
                )
                let city: City?
                if let cached = cityCache[key] {
                    city = cached
                } else {
                    city = gazetteer.largestCity(near: key, withinKm: config.placeRadiusKm)
                        ?? gazetteer.nearestCity(to: key, withinKm: 100)
                    cityCache[key] = city
                }
                if let city { counts[city.id, default: (city, 0)].count += 1 }
            }
            return counts.values
                .sorted { $0.count != $1.count ? $0.count > $1.count : $0.city.id < $1.city.id }
                .map { EventPlace(cityID: $0.city.id, cityName: $0.city.name, countryCode: $0.city.countryCode, photoCount: $0.count) }
        }

        /// A rough 0...1 score. Trips outrank holidays, which outrank day
        /// events; within a kind, more photos, more days, more distance, a
        /// clear theme, supporting holiday content and favourites all help.
        private func confidence(of event: PhotoEvent, records: [PhotoRecord]) -> Double {
            var score: Double
            switch event.kind {
            case .trip: score = 0.45
            case .holiday: score = 0.35
            case .dayEvent: score = 0.15
            }
            let count = Double(records.count)
            score += min(count, 200) / 200 * 0.2
            if event.kind == .trip {
                score += Double(min(event.dayCount, 10)) / 10 * 0.1
                score += min(event.distanceFromHomeKm ?? 0, 5000) / 5000 * 0.1
            }
            if !event.themes.isEmpty { score += 0.05 }
            if let holiday = event.holiday, let definition = calendar.definition(for: holiday.id) {
                score += ThemeResolver.share(of: records, withAnyOf: definition.supportingLabels, config: config) * 0.05
            }
            score += Double(records.filter(\.isFavorite).count) / count * 0.05
            return min(1, score)
        }
    }
}
