import Foundation

/// First day of the lunar year (Tết) for 2000 to 2050, as observed in Vietnam.
///
/// A fixed table avoids lunar-calendar arithmetic at run time. Vietnam
/// computes the new moon at UTC+7 and China at UTC+8, so the two differ in
/// 2007 (17 vs 18 February) and 2030 (2 vs 3 February); this table follows
/// Vietnam. The holiday window is several days wide, so photos taken for
/// Chinese New Year in those years are still matched.
public enum LunarNewYearTable {
    public static let firstYear = 2000
    public static let lastYear = 2050

    /// (month, day) of the first day, indexed by `year - firstYear`.
    private static let firstDays: [(Int, Int)] = [
        (2, 5), (1, 24), (2, 12), (2, 1), (1, 22), (2, 9), (1, 29), (2, 17), (2, 7), (1, 26),  // 2000-2009
        (2, 14), (2, 3), (1, 23), (2, 10), (1, 31), (2, 19), (2, 8), (1, 28), (2, 16), (2, 5),  // 2010-2019
        (1, 25), (2, 12), (2, 1), (1, 22), (2, 10), (1, 29), (2, 17), (2, 6), (1, 26), (2, 13), // 2020-2029
        (2, 2), (1, 23), (2, 11), (1, 31), (2, 19), (2, 8), (1, 28), (2, 15), (2, 4), (1, 24),  // 2030-2039
        (2, 12), (2, 1), (1, 22), (2, 10), (1, 30), (2, 17), (2, 6), (1, 26), (2, 14), (2, 2),  // 2040-2049
        (1, 23),                                                                                // 2050
    ]

    /// The first day of the lunar year that begins in the given Gregorian year,
    /// or nil outside the table.
    public static func firstDay(inYear year: Int) -> CivilDate? {
        guard year >= firstYear, year <= lastYear else { return nil }
        let (month, day) = firstDays[year - firstYear]
        return CivilDate(year: year, month: month, day: day)
    }
}
