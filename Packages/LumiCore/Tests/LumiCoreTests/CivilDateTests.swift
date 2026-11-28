import Testing
@testable import LumiCore

@Suite struct CivilDateTests {
    @Test func epochIsDayZero() {
        #expect(CivilDate(dayNumber: 0) == CivilDate(year: 1970, month: 1, day: 1))
        #expect(CivilDate(year: 1970, month: 1, day: 1).dayNumber == 0)
    }

    @Test func knownDates() {
        #expect(CivilDate(year: 2000, month: 3, day: 1).dayNumber == 11_017)
        #expect(CivilDate(year: 2026, month: 12, day: 25).dayNumber == 20_812)
        #expect(CivilDate(dayNumber: -1) == CivilDate(year: 1969, month: 12, day: 31))
    }

    @Test func leapDays() {
        let feb28 = CivilDate(year: 2024, month: 2, day: 28).dayNumber
        #expect(CivilDate(dayNumber: feb28 + 1) == CivilDate(year: 2024, month: 2, day: 29))
        #expect(CivilDate(dayNumber: feb28 + 2) == CivilDate(year: 2024, month: 3, day: 1))
        let feb28In2100 = CivilDate(year: 2100, month: 2, day: 28).dayNumber
        #expect(CivilDate(dayNumber: feb28In2100 + 1) == CivilDate(year: 2100, month: 3, day: 1))
    }

    @Test func roundTripsEveryDayFor150Years() {
        let start = CivilDate(year: 1950, month: 1, day: 1).dayNumber
        let end = CivilDate(year: 2100, month: 12, day: 31).dayNumber
        var previous = CivilDate(dayNumber: start - 1)
        for day in start...end {
            let date = CivilDate(dayNumber: day)
            #expect(date.dayNumber == day)
            #expect(previous < date)
            previous = date
        }
    }

    @Test func agreesWithLocalDay() {
        let record = PhotoRecord(id: "a", takenAt: date("2026-12-24T14:30:00Z"), location: Place.sydney)
        // 14:30 UTC is 00:30 the next day at UTC+10, the offset derived from Sydney's longitude.
        #expect(CivilDate(dayNumber: LocalDay.dayNumber(for: record)) == CivilDate(year: 2026, month: 12, day: 25))
    }
}
