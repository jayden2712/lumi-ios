import Foundation

/// Turns events into album drafts: a title, an explanation and a stable key.
public enum AlbumNamer {
    /// - Parameters:
    ///   - events: Events from `EventBuilder`, in any order.
    ///   - homeCountryCode: Used to decide between country and city names.
    ///   - config: Supplies the grid size for day-event keys.
    /// - Returns: One draft per event, in order of the events' first photo.
    public static func drafts(
        for events: [PhotoEvent],
        homeCountryCode: String? = nil,
        language: AlbumLanguage = .english,
        config: GroupingConfig = .default
    ) -> [AlbumDraft] {
        let ordered = events.sorted { lhs, rhs in
            lhs.start != rhs.start ? lhs.start < rhs.start : (lhs.photoIDs.first ?? "") < (rhs.photoIDs.first ?? "")
        }
        var drafts = ordered.map { event in
            AlbumDraft(
                stableKey: stableKey(for: event, homeCountryCode: homeCountryCode, config: config),
                title: title(for: event, homeCountryCode: homeCountryCode, language: language),
                reason: reason(for: event, language: language),
                event: event
            )
        }
        makeTitlesUnique(&drafts, language: language)
        makeKeysUnique(&drafts)
        return drafts
    }

    // MARK: Dates

    /// The event's local start day, falling back to the UTC day when the
    /// builder did not fill it in.
    private static func startDay(_ event: PhotoEvent) -> CivilDate {
        event.startDay ?? CivilDate(dayNumber: Int((event.start.timeIntervalSince1970 / 86_400).rounded(.down)))
    }

    private static func endDay(_ event: PhotoEvent) -> CivilDate {
        event.endDay ?? CivilDate(dayNumber: Int((event.end.timeIntervalSince1970 / 86_400).rounded(.down)))
    }

    // MARK: Places

    /// Countries of an event's photos, most photos first.
    private static func countries(of event: PhotoEvent) -> [(code: String, photoCount: Int)] {
        var counts: [String: Int] = [:]
        for place in event.places { counts[place.countryCode, default: 0] += place.photoCount }
        return counts
            .map { (code: $0.key, photoCount: $0.value) }
            .sorted { $0.photoCount != $1.photoCount ? $0.photoCount > $1.photoCount : $0.code < $1.code }
    }

    /// Cities holding at least a tenth of the event's located photos.
    private static func significantCities(of event: PhotoEvent) -> [EventPlace] {
        let total = event.places.map(\.photoCount).reduce(0, +)
        return event.places.filter { $0.photoCount * 10 >= total }
    }

    /// The place name for a trip: a country when abroad across several
    /// cities, otherwise the main city.
    private static func tripPlaceName(_ event: PhotoEvent, homeCountryCode: String?, _ language: AlbumLanguage) -> String? {
        let countries = countries(of: event)
        guard let top = countries.first, let mainCity = event.places.first else { return nil }
        let abroad = countries.filter { $0.code != homeCountryCode }
        if abroad.isEmpty { return mainCity.cityName }
        if abroad.count >= 2 {
            return NameTemplates.joined(
                NameTemplates.countryName(abroad[0].code, language),
                NameTemplates.countryName(abroad[1].code, language),
                language
            )
        }
        let country = abroad[0].code
        let cities = significantCities(of: event).filter { $0.countryCode == country }
        if cities.count == 1, top.code == country { return cities[0].cityName }
        return NameTemplates.countryName(country, language)
    }

    /// The country a holiday was spent in.
    private static func holidayPlaceName(_ event: PhotoEvent, _ language: AlbumLanguage) -> String? {
        countries(of: event).first.map { NameTemplates.countryName($0.code, language) }
    }

    // MARK: Titles and reasons

    static func title(for event: PhotoEvent, homeCountryCode: String?, language: AlbumLanguage) -> String {
        if let holiday = event.holiday {
            return NameTemplates.holidayTitle(
                holiday: holiday.id,
                year: holiday.year,
                place: holidayPlaceName(event, language),
                language
            )
        }
        switch event.kind {
        case .trip:
            return NameTemplates.tripTitle(
                place: tripPlaceName(event, homeCountryCode: homeCountryCode, language),
                start: startDay(event),
                end: endDay(event),
                language
            )
        case .dayEvent, .holiday:
            return NameTemplates.dayEventTitle(
                theme: event.themes.first.map { NameTemplates.themeName($0.theme.id, language) },
                place: event.places.first?.cityName,
                on: startDay(event),
                language
            )
        }
    }

    static func reason(for event: PhotoEvent, language: AlbumLanguage) -> String {
        if event.kind == .trip {
            // A trip always spans at least the days between its first and last photo.
            let span = endDay(event).dayNumber - startDay(event).dayNumber + 1
            return NameTemplates.tripReason(
                photos: event.photoIDs.count,
                days: max(span, event.dayCount),
                distanceKm: event.distanceFromHomeKm,
                language
            )
        }
        return NameTemplates.datedReason(
            photos: event.photoIDs.count,
            start: startDay(event),
            end: endDay(event),
            language
        )
    }

    // MARK: Stable keys

    static func stableKey(for event: PhotoEvent, homeCountryCode: String?, config: GroupingConfig) -> String {
        let start = startDay(event)
        let date = "\(start.year)-\(twoDigits(start.month))-\(twoDigits(start.day))"
        if event.kind != .trip, let holiday = event.holiday {
            let country = countries(of: event).first?.code ?? "none"
            return "holiday:\(holiday.id):\(holiday.year):\(country)"
        }
        switch event.kind {
        case .trip:
            let abroad = countries(of: event).filter { $0.code != homeCountryCode }
            let anchor = abroad.first?.code ?? event.places.first.map { String($0.cityID) } ?? "none"
            return "trip:\(date):\(anchor)"
        case .dayEvent, .holiday:
            let cell = event.center.map { center -> String in
                let cell = GridCell(containing: center, sizeKm: config.eventJumpKm)
                return "\(cell.row).\(cell.column)"
            } ?? "none"
            return "day:\(date):\(cell)"
        }
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    // MARK: Uniqueness

    /// When several drafts share a title, every one after the first gets its
    /// start date appended.
    private static func makeTitlesUnique(_ drafts: inout [AlbumDraft], language: AlbumLanguage) {
        var seen: Set<String> = []
        for index in drafts.indices {
            var title = drafts[index].title
            if seen.contains(title) {
                title = NameTemplates.disambiguated(title, start: startDay(drafts[index].event), language)
                var counter = 2
                let base = title
                while seen.contains(title) {
                    title = "\(base) \(counter)"
                    counter += 1
                }
                drafts[index].title = title
            }
            seen.insert(title)
        }
    }

    /// Two events on the same day in the same map cell would share a key; the
    /// later ones get "#2", "#3" and so on.
    private static func makeKeysUnique(_ drafts: inout [AlbumDraft]) {
        var counts: [String: Int] = [:]
        for index in drafts.indices {
            let key = drafts[index].stableKey
            counts[key, default: 0] += 1
            if let count = counts[key], count > 1 { drafts[index].stableKey = "\(key)#\(count)" }
        }
    }
}
