import Foundation

/// One occurrence of a holiday, such as Christmas 2026.
public struct Holiday: Sendable, Hashable, Codable {
    /// Matches `HolidayDefinition.id`.
    public var id: String
    /// The year used in album names. New Year's Eve 2026 belongs to New Year 2027.
    public var year: Int

    public init(id: String, year: Int) {
        self.id = id
        self.year = year
    }
}

/// When a holiday happens and how it is recognised. Holidays are data, so
/// adding one does not change the algorithm.
public struct HolidayDefinition: Sendable, Hashable {
    public enum Rule: Sendable, Hashable {
        /// Fixed Gregorian dates. A range may wrap past the end of the year,
        /// in which case the holiday is named for the year it ends in.
        case fixed(startMonth: Int, startDay: Int, endMonth: Int, endDay: Int)
        /// Days around the first day of the lunar year.
        case lunarNewYear(daysBefore: Int, daysAfter: Int)
    }

    public var id: String
    public var rule: Rule
    /// When true the calendar alone is not enough: photos must also carry one
    /// of `supportingLabels`.
    public var requiresContent: Bool
    /// Content labels that make this holiday more likely.
    public var supportingLabels: Set<String>

    public init(id: String, rule: Rule, requiresContent: Bool = false, supportingLabels: Set<String> = []) {
        self.id = id
        self.rule = rule
        self.requiresContent = requiresContent
        self.supportingLabels = supportingLabels
    }
}

public struct HolidayCalendar: Sendable, Hashable {
    public var definitions: [HolidayDefinition]

    public init(definitions: [HolidayDefinition]) {
        self.definitions = definitions
    }

    /// The holidays from docs/04-grouping-and-naming.md. The supporting labels
    /// are provisional until Vision's real label list is read on a device.
    public static let standard = HolidayCalendar(definitions: [
        HolidayDefinition(
            id: "christmas",
            rule: .fixed(startMonth: 12, startDay: 24, endMonth: 12, endDay: 26),
            supportingLabels: ["christmas_tree", "christmas_decoration", "santa_claus", "gift"]
        ),
        HolidayDefinition(
            id: "new_year",
            rule: .fixed(startMonth: 12, startDay: 31, endMonth: 1, endDay: 1),
            supportingLabels: ["fireworks"]
        ),
        HolidayDefinition(
            id: "lunar_new_year",
            rule: .lunarNewYear(daysBefore: 2, daysAfter: 4),
            supportingLabels: ["fireworks", "lantern", "red_envelope", "blossom"]
        ),
        HolidayDefinition(
            id: "halloween",
            rule: .fixed(startMonth: 10, startDay: 31, endMonth: 10, endDay: 31),
            requiresContent: true,
            supportingLabels: ["pumpkin", "jack_o_lantern", "costume"]
        ),
    ])

    public func definition(for id: String) -> HolidayDefinition? {
        definitions.first { $0.id == id }
    }

    /// Every holiday whose date range contains the given local date, in
    /// definition order. Content requirements are not checked here.
    public func holidays(on date: CivilDate) -> [Holiday] {
        definitions.compactMap { definition in
            Self.year(of: definition.rule, containing: date).map { Holiday(id: definition.id, year: $0) }
        }
    }

    /// Holidays on the local day a photo was taken.
    public func holidays(for record: PhotoRecord, fallbackOffsetSeconds: Int = 0) -> [Holiday] {
        let day = LocalDay.dayNumber(for: record, fallbackOffsetSeconds: fallbackOffsetSeconds)
        return holidays(on: CivilDate(dayNumber: day))
    }

    private static func year(of rule: HolidayDefinition.Rule, containing date: CivilDate) -> Int? {
        switch rule {
        case let .fixed(startMonth, startDay, endMonth, endDay):
            let position = (date.month, date.day)
            let start = (startMonth, startDay)
            let end = (endMonth, endDay)
            if start <= end {
                return position >= start && position <= end ? date.year : nil
            }
            // The range wraps past 31 December.
            if position >= start { return date.year + 1 }
            if position <= end { return date.year }
            return nil
        case let .lunarNewYear(daysBefore, daysAfter):
            guard let first = LunarNewYearTable.firstDay(inYear: date.year) else { return nil }
            let offset = date.dayNumber - first.dayNumber
            return offset >= -daysBefore && offset <= daysAfter ? date.year : nil
        }
    }
}
