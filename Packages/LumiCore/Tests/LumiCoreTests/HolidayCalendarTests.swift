import Foundation
import Testing
@testable import LumiCore

@Suite struct HolidayCalendarTests {
    private let calendar = HolidayCalendar.standard

    private func ids(_ year: Int, _ month: Int, _ day: Int) -> [String] {
        calendar.holidays(on: CivilDate(year: year, month: month, day: day)).map(\.id)
    }

    @Test func christmasCoversThe24thToThe26th() {
        #expect(ids(2026, 12, 23).isEmpty)
        #expect(ids(2026, 12, 24) == ["christmas"])
        #expect(ids(2026, 12, 25) == ["christmas"])
        #expect(ids(2026, 12, 26) == ["christmas"])
        #expect(ids(2026, 12, 27).isEmpty)
        #expect(calendar.holidays(on: CivilDate(year: 2026, month: 12, day: 25)).first?.year == 2026)
    }

    @Test func newYearsEveBelongsToTheComingYear() {
        let eve = calendar.holidays(on: CivilDate(year: 2026, month: 12, day: 31))
        let day = calendar.holidays(on: CivilDate(year: 2027, month: 1, day: 1))
        #expect(eve == [Holiday(id: "new_year", year: 2027)])
        #expect(day == [Holiday(id: "new_year", year: 2027)])
        #expect(ids(2026, 12, 30).isEmpty)
        #expect(ids(2027, 1, 2).isEmpty)
    }

    @Test func lunarNewYear2026RunsFromTwoDaysBeforeToTheFifthDay() {
        // The first day is 17 February 2026.
        #expect(ids(2026, 2, 14).isEmpty)
        #expect(ids(2026, 2, 15) == ["lunar_new_year"])
        #expect(ids(2026, 2, 17) == ["lunar_new_year"])
        #expect(ids(2026, 2, 21) == ["lunar_new_year"])
        #expect(ids(2026, 2, 22).isEmpty)
    }

    @Test func lunarNewYearWindowCanStartInJanuaryAndEndInFebruary() {
        // The first day is 1 February 2022.
        #expect(ids(2022, 1, 30) == ["lunar_new_year"])
        #expect(ids(2022, 2, 5) == ["lunar_new_year"])
        #expect(calendar.holidays(on: CivilDate(year: 2022, month: 1, day: 30)).first?.year == 2022)
    }

    @Test func noLunarNewYearOutsideTheTable() {
        #expect(ids(1999, 2, 16).isEmpty)
        #expect(ids(2051, 2, 11).isEmpty)
    }

    @Test func halloweenIsListedButNeedsContent() {
        #expect(ids(2026, 10, 31) == ["halloween"])
        #expect(calendar.definition(for: "halloween")?.requiresContent == true)
        #expect(calendar.definition(for: "christmas")?.requiresContent == false)
    }

    @Test func anOrdinaryDayHasNoHoliday() {
        #expect(ids(2026, 6, 10).isEmpty)
    }

    @Test func aPhotoIsMatchedOnItsLocalDay() {
        // 22:30 UTC on 23 December is already the 24th in Sydney but still the 23rd in New York.
        let instant = date("2026-12-23T22:30:00Z")
        let inSydney = PhotoRecord(id: "a", takenAt: instant, location: Place.sydney)
        let inNewYork = PhotoRecord(id: "b", takenAt: instant, location: Place.newYork)
        #expect(calendar.holidays(for: inSydney).map(\.id) == ["christmas"])
        #expect(calendar.holidays(for: inNewYork).isEmpty)
    }

    @Test func aPhotoWithoutLocationUsesTheFallbackOffset() {
        let record = PhotoRecord(id: "a", takenAt: date("2026-12-23T22:30:00Z"))
        #expect(calendar.holidays(for: record).isEmpty)
        #expect(calendar.holidays(for: record, fallbackOffsetSeconds: 11 * 3600).map(\.id) == ["christmas"])
    }

    @Test func aCustomHolidayNeedsNoCodeChange() {
        let custom = HolidayCalendar(definitions: [
            HolidayDefinition(id: "australia_day", rule: .fixed(startMonth: 1, startDay: 26, endMonth: 1, endDay: 26))
        ])
        #expect(custom.holidays(on: CivilDate(year: 2026, month: 1, day: 26)) == [Holiday(id: "australia_day", year: 2026)])
        #expect(custom.definition(for: "christmas") == nil)
    }
}

@Suite struct LunarNewYearTableTests {
    @Test func knownFirstDays() {
        #expect(LunarNewYearTable.firstDay(inYear: 2000) == CivilDate(year: 2000, month: 2, day: 5))
        #expect(LunarNewYearTable.firstDay(inYear: 2024) == CivilDate(year: 2024, month: 2, day: 10))
        #expect(LunarNewYearTable.firstDay(inYear: 2025) == CivilDate(year: 2025, month: 1, day: 29))
        #expect(LunarNewYearTable.firstDay(inYear: 2026) == CivilDate(year: 2026, month: 2, day: 17))
        #expect(LunarNewYearTable.firstDay(inYear: 2050) == CivilDate(year: 2050, month: 1, day: 23))
    }

    @Test func followsVietnamWhereItDiffersFromChina() {
        #expect(LunarNewYearTable.firstDay(inYear: 2007) == CivilDate(year: 2007, month: 2, day: 17))
        #expect(LunarNewYearTable.firstDay(inYear: 2030) == CivilDate(year: 2030, month: 2, day: 2))
    }

    @Test func coversEveryYearInRangeAndNothingOutside() {
        #expect(LunarNewYearTable.firstDay(inYear: 1999) == nil)
        #expect(LunarNewYearTable.firstDay(inYear: 2051) == nil)
        for year in LunarNewYearTable.firstYear...LunarNewYearTable.lastYear {
            #expect(LunarNewYearTable.firstDay(inYear: year) != nil)
        }
    }

    @Test func everyFirstDayFallsBetween21JanuaryAnd20February() throws {
        for year in LunarNewYearTable.firstYear...LunarNewYearTable.lastYear {
            let first = try #require(LunarNewYearTable.firstDay(inYear: year))
            #expect(first >= CivilDate(year: year, month: 1, day: 21))
            #expect(first <= CivilDate(year: year, month: 2, day: 20))
        }
    }

    @Test func consecutiveLunarYearsAre353To385DaysLong() throws {
        for year in LunarNewYearTable.firstYear..<LunarNewYearTable.lastYear {
            let this = try #require(LunarNewYearTable.firstDay(inYear: year))
            let next = try #require(LunarNewYearTable.firstDay(inYear: year + 1))
            let length = next.dayNumber - this.dayNumber
            #expect((353...385).contains(length), "lunar year \(year) is \(length) days")
        }
    }

    #if canImport(Darwin) || os(Linux)
    @Test func matchesTheSystemLunarCalendarInVietnamTime() throws {
        var lunar = Calendar(identifier: .chinese)
        var gregorian = Calendar(identifier: .gregorian)
        let hanoi = try #require(TimeZone(identifier: "Asia/Ho_Chi_Minh"))
        lunar.timeZone = hanoi
        gregorian.timeZone = hanoi
        // The system calendar follows China (UTC+8), so the two known Vietnamese
        // differences are one day earlier than it reports.
        let vietnamIsOneDayEarlier: Set<Int> = [2007, 2030]
        for year in LunarNewYearTable.firstYear...LunarNewYearTable.lastYear {
            let first = try #require(LunarNewYearTable.firstDay(inYear: year))
            let shift = vietnamIsOneDayEarlier.contains(year) ? 1 : 0
            let noon = try #require(gregorian.date(from: DateComponents(year: first.year, month: first.month, day: first.day + shift, hour: 12)))
            let parts = lunar.dateComponents([.month, .day, .isLeapMonth], from: noon)
            #expect(parts.month == 1 && parts.day == 1 && parts.isLeapMonth != true, "year \(year)")
        }
    }
    #endif
}
