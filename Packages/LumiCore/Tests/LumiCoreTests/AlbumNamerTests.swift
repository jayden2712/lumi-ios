import Foundation
import Testing
@testable import LumiCore

@Suite struct AlbumNamerTests {
    private func place(_ id: Int, _ city: String, _ country: String, _ count: Int) -> EventPlace {
        EventPlace(cityID: id, cityName: city, countryCode: country, photoCount: count)
    }

    private func event(
        _ kind: PhotoEvent.Kind,
        from start: CivilDate,
        to end: CivilDate? = nil,
        photos: Int = 20,
        places: [EventPlace] = [],
        holiday: Holiday? = nil,
        themes: [String] = [],
        distanceKm: Double? = nil,
        center: GeoPoint? = nil,
        idPrefix: String = "p"
    ) -> PhotoEvent {
        let end = end ?? start
        var event = PhotoEvent(
            kind: kind,
            start: Date(timeIntervalSince1970: Double(start.dayNumber) * 86_400 + 3600),
            end: Date(timeIntervalSince1970: Double(end.dayNumber) * 86_400 + 7200),
            photoIDs: (0..<photos).map { "\(idPrefix)-\(start.dayNumber)-\($0)" },
            dayCount: end.dayNumber - start.dayNumber + 1,
            distanceFromHomeKm: distanceKm
        )
        event.startDay = start
        event.endDay = end
        event.places = places
        event.holiday = holiday
        event.themes = themes.map { ThemeMatch(theme: Theme(id: $0), share: 0.5) }
        event.center = center
        return event
    }

    private func titles(_ event: PhotoEvent, home: String? = "AU") -> [String] {
        AlbumLanguage.allCases.map { language in
            AlbumNamer.drafts(for: [event], homeCountryCode: home, language: language)[0].title
        }
    }

    private let oct1 = CivilDate(year: 2026, month: 10, day: 1)
    private let oct9 = CivilDate(year: 2026, month: 10, day: 9)

    // MARK: Trips

    @Test func tripAbroadAcrossSeveralCitiesUsesTheCountry() {
        let trip = event(.trip, from: oct1, to: oct9, places: [
            place(1, "Beijing", "CN", 60), place(2, "Xi’an", "CN", 60), place(3, "Shanghai", "CN", 60),
        ])
        #expect(titles(trip) == ["China trip, Oct 2026", "Chuyến đi Trung Quốc 10/2026"])
    }

    @Test func tripAbroadInOneCityUsesTheCity() {
        let trip = event(.trip, from: oct1, to: oct9, places: [place(1, "Tokyo", "JP", 90), place(2, "Yokohama", "JP", 5)])
        #expect(titles(trip) == ["Tokyo trip, Oct 2026", "Chuyến đi Tokyo 10/2026"])
    }

    @Test func tripInTheHomeCountryUsesTheCity() {
        let trip = event(.trip, from: CivilDate(year: 2026, month: 3, day: 2), to: CivilDate(year: 2026, month: 3, day: 4),
                         places: [place(1, "Melbourne", "AU", 20)])
        #expect(titles(trip) == ["Melbourne trip, Mar 2026", "Chuyến đi Melbourne 03/2026"])
    }

    @Test func tripSpanningTwoMonthsNamesBoth() {
        let trip = event(.trip, from: CivilDate(year: 2026, month: 12, day: 20), to: CivilDate(year: 2027, month: 1, day: 5),
                         places: [place(1, "Tokyo", "JP", 40), place(2, "Osaka", "JP", 40)])
        #expect(titles(trip) == ["Japan trip, Dec 2026 to Jan 2027", "Chuyến đi Nhật Bản 12/2026 đến 01/2027"])
    }

    @Test func tripAcrossTwoCountriesNamesBoth() {
        let trip = event(.trip, from: oct1, to: oct9, places: [place(1, "Tokyo", "JP", 60), place(2, "Seoul", "KR", 30)])
        #expect(titles(trip) == ["Japan and South Korea trip, Oct 2026", "Chuyến đi Nhật Bản và Hàn Quốc 10/2026"])
    }

    @Test func aStopoverAtHomeCountryCityDoesNotHideTheDestination() {
        // Photos in Melbourne on the way out, then mostly Vietnam.
        let trip = event(.trip, from: oct1, to: oct9, places: [place(1, "Hanoi", "VN", 50), place(2, "Da Nang", "VN", 30), place(3, "Melbourne", "AU", 10)])
        #expect(titles(trip) == ["Vietnam trip, Oct 2026", "Chuyến đi Việt Nam 10/2026"])
    }

    @Test func tripWithoutAnyPlace() {
        #expect(titles(event(.trip, from: oct1, to: oct9)) == ["Trip, Oct 2026", "Chuyến đi 10/2026"])
    }

    @Test func tripWithUnknownHomeCountryStillGetsAName() {
        let trip = event(.trip, from: oct1, to: oct9, places: [place(1, "Beijing", "CN", 60), place(2, "Shanghai", "CN", 60)])
        #expect(titles(trip, home: nil) == ["China trip, Oct 2026", "Chuyến đi Trung Quốc 10/2026"])
    }

    @Test func aTripMostlyInsideAHolidayIsNamedForTheHoliday() {
        let trip = event(.trip, from: CivilDate(year: 2026, month: 12, day: 24), to: CivilDate(year: 2026, month: 12, day: 27),
                         places: [place(1, "Tokyo", "JP", 35)], holiday: Holiday(id: "christmas", year: 2026))
        #expect(titles(trip) == ["Christmas in Japan 2026", "Giáng sinh ở Nhật Bản 2026"])
    }

    // MARK: Holidays

    @Test func holidayAtHome() {
        let christmas = event(.holiday, from: CivilDate(year: 2026, month: 12, day: 24), to: CivilDate(year: 2026, month: 12, day: 25),
                              places: [place(1, "Sydney", "AU", 30)], holiday: Holiday(id: "christmas", year: 2026))
        #expect(titles(christmas) == ["Christmas in Australia 2026", "Giáng sinh ở Úc 2026"])
    }

    @Test func lunarNewYearPutsTheYearFirst() {
        let tet = event(.holiday, from: CivilDate(year: 2026, month: 2, day: 17), places: [place(1, "Hanoi", "VN", 30)],
                        holiday: Holiday(id: "lunar_new_year", year: 2026))
        #expect(titles(tet) == ["Lunar New Year 2026 in Vietnam", "Tết 2026 ở Việt Nam"])
    }

    @Test func newYearUsesTheComingYear() {
        let newYear = event(.holiday, from: CivilDate(year: 2026, month: 12, day: 31), to: CivilDate(year: 2027, month: 1, day: 1),
                            places: [place(1, "Sydney", "AU", 20)], holiday: Holiday(id: "new_year", year: 2027))
        #expect(titles(newYear) == ["New Year in Australia 2027", "Năm mới ở Úc 2027"])
    }

    @Test func holidayWithoutAPlace() {
        let christmas = event(.holiday, from: CivilDate(year: 2026, month: 12, day: 25), holiday: Holiday(id: "christmas", year: 2026))
        #expect(titles(christmas) == ["Christmas 2026", "Giáng sinh 2026"])
    }

    @Test func anUnknownHolidayFallsBackToItsId() {
        let custom = event(.holiday, from: CivilDate(year: 2026, month: 9, day: 25), places: [place(1, "Hanoi", "VN", 20)],
                           holiday: Holiday(id: "mid_autumn", year: 2026))
        #expect(titles(custom) == ["Mid autumn in Vietnam 2026", "Mid autumn ở Việt Nam 2026"])
    }

    // MARK: Day events

    private let feb14 = CivilDate(year: 2026, month: 2, day: 14)

    @Test func dayEventWithThemeAndPlace() {
        let beach = event(.dayEvent, from: feb14, places: [place(1, "Bondi", "AU", 20)], themes: ["beach"])
        #expect(titles(beach) == ["Beach at Bondi, 14 Feb 2026", "Bãi biển ở Bondi, 14/02/2026"])
    }

    @Test func dayEventWithPlaceOnly() {
        let event = event(.dayEvent, from: feb14, places: [place(1, "Bondi", "AU", 20)])
        #expect(titles(event) == ["Bondi, 14 Feb 2026", "Bondi, 14/02/2026"])
    }

    @Test func dayEventWithThemeOnly() {
        let event = event(.dayEvent, from: feb14, themes: ["birthday"])
        #expect(titles(event) == ["Birthday party, 14 Feb 2026", "Tiệc sinh nhật, 14/02/2026"])
    }

    @Test func dayEventWithNothingButADate() {
        #expect(titles(event(.dayEvent, from: feb14)) == ["14 Feb 2026", "Ngày 14/02/2026"])
    }

    @Test func theStrongestThemeIsUsed() {
        let event = event(.dayEvent, from: feb14, places: [place(1, "Sydney", "AU", 20)], themes: ["food", "beach"])
        #expect(titles(event).first == "Food at Sydney, 14 Feb 2026")
    }

    // MARK: Reasons

    @Test func tripReason() {
        let trip = event(.trip, from: oct1, to: oct9, photos: 312, places: [place(1, "Beijing", "CN", 312)], distanceKm: 8_934)
        #expect(AlbumNamer.reason(for: trip, language: .english) == "312 photos over 9 days, 8,900 km from home")
        #expect(AlbumNamer.reason(for: trip, language: .vietnamese) == "312 ảnh trong 9 ngày, cách nhà 8.900 km")
    }

    @Test func shortTripDistanceIsRoundedToTens() {
        let trip = event(.trip, from: oct1, to: CivilDate(year: 2026, month: 10, day: 2), photos: 1_250, distanceKm: 713.6)
        #expect(AlbumNamer.reason(for: trip, language: .english) == "1,250 photos over 2 days, 710 km from home")
    }

    @Test func tripReasonWithoutDistance() {
        let trip = event(.trip, from: oct1, to: oct9, photos: 40)
        #expect(AlbumNamer.reason(for: trip, language: .english) == "40 photos over 9 days")
    }

    @Test func singleDayReason() {
        let beach = event(.dayEvent, from: feb14, photos: 22)
        #expect(AlbumNamer.reason(for: beach, language: .english) == "22 photos on 14 Feb 2026")
        #expect(AlbumNamer.reason(for: beach, language: .vietnamese) == "22 ảnh ngày 14/02/2026")
    }

    @Test func multiDayHolidayReason() {
        let christmas = event(.holiday, from: CivilDate(year: 2026, month: 12, day: 24), to: CivilDate(year: 2026, month: 12, day: 25),
                              photos: 41, holiday: Holiday(id: "christmas", year: 2026))
        #expect(AlbumNamer.reason(for: christmas, language: .english) == "41 photos from 24 Dec 2026 to 25 Dec 2026")
        #expect(AlbumNamer.reason(for: christmas, language: .vietnamese) == "41 ảnh từ 24/12/2026 đến 25/12/2026")
    }

    // MARK: Keys and uniqueness

    @Test func stableKeys() {
        let china = event(.trip, from: oct1, to: oct9, places: [place(1, "Beijing", "CN", 60)])
        let melbourne = event(.trip, from: oct1, to: oct9, places: [place(2_158_177, "Melbourne", "AU", 60)])
        let nowhere = event(.trip, from: oct1, to: oct9)
        let christmas = event(.holiday, from: CivilDate(year: 2026, month: 12, day: 24), places: [place(1, "Sydney", "AU", 30)],
                              holiday: Holiday(id: "christmas", year: 2026))
        let beach = event(.dayEvent, from: feb14, center: Place.bondi)
        let undated = event(.dayEvent, from: feb14)
        func key(_ event: PhotoEvent) -> String { AlbumNamer.stableKey(for: event, homeCountryCode: "AU", config: .default) }

        #expect(key(china) == "trip:2026-10-01:CN")
        #expect(key(melbourne) == "trip:2026-10-01:2158177")
        #expect(key(nowhere) == "trip:2026-10-01:none")
        #expect(key(christmas) == "holiday:christmas:2026:AU")
        #expect(key(beach).hasPrefix("day:2026-02-14:"))
        #expect(key(beach) != "day:2026-02-14:none")
        #expect(key(undated) == "day:2026-02-14:none")
    }

    @Test func aTripKeepsATripKeyEvenWhenNamedForAHoliday() {
        let trip = event(.trip, from: CivilDate(year: 2026, month: 12, day: 24), to: CivilDate(year: 2026, month: 12, day: 27),
                         places: [place(1, "Tokyo", "JP", 35)], holiday: Holiday(id: "christmas", year: 2026))
        #expect(AlbumNamer.stableKey(for: trip, homeCountryCode: "AU", config: .default) == "trip:2026-12-24:JP")
    }

    @Test func theKeyDoesNotChangeWhenPhotosAreAdded() {
        let before = event(.trip, from: oct1, to: oct9, photos: 100, places: [place(1, "Beijing", "CN", 100)])
        let after = event(.trip, from: oct1, to: oct9, photos: 120, places: [place(1, "Beijing", "CN", 110), place(2, "Tianjin", "CN", 10)])
        let keys = [before, after].map { AlbumNamer.stableKey(for: $0, homeCountryCode: "AU", config: .default) }
        #expect(keys[0] == keys[1])
    }

    @Test func duplicateTitlesGetTheirStartDate() {
        let first = event(.trip, from: CivilDate(year: 2026, month: 3, day: 2), to: CivilDate(year: 2026, month: 3, day: 4),
                          places: [place(1, "Melbourne", "AU", 20)], idPrefix: "a")
        let second = event(.trip, from: CivilDate(year: 2026, month: 3, day: 20), to: CivilDate(year: 2026, month: 3, day: 22),
                           places: [place(1, "Melbourne", "AU", 20)], idPrefix: "b")
        let english = AlbumNamer.drafts(for: [second, first], homeCountryCode: "AU", language: .english)
        #expect(english.map(\.title) == ["Melbourne trip, Mar 2026", "Melbourne trip, Mar 2026 (from 20 Mar)"])
        let vietnamese = AlbumNamer.drafts(for: [first, second], homeCountryCode: "AU", language: .vietnamese)
        #expect(vietnamese.map(\.title) == ["Chuyến đi Melbourne 03/2026", "Chuyến đi Melbourne 03/2026 (từ 20/03)"])
        #expect(Set(english.map(\.stableKey)).count == 2)
    }

    @Test func twoEventsOnTheSameDayInTheSamePlaceGetDistinctTitlesAndKeys() {
        var morning = event(.dayEvent, from: feb14, places: [place(1, "Sydney", "AU", 20)], center: Place.sydney, idPrefix: "am")
        var evening = event(.dayEvent, from: feb14, places: [place(1, "Sydney", "AU", 20)], center: Place.sydney, idPrefix: "pm")
        morning.start = date("2026-02-13T22:00:00Z")
        evening.start = date("2026-02-14T08:00:00Z")
        let drafts = AlbumNamer.drafts(for: [morning, evening], homeCountryCode: "AU")
        #expect(Set(drafts.map(\.title)).count == 2)
        #expect(Set(drafts.map(\.stableKey)).count == 2)
        #expect(drafts[1].stableKey.hasSuffix("#2"))
    }

    @Test func draftsComeBackInStartOrderWithTheirEvents() {
        let later = event(.dayEvent, from: CivilDate(year: 2026, month: 6, day: 1), idPrefix: "later")
        let earlier = event(.dayEvent, from: feb14, idPrefix: "earlier")
        let drafts = AlbumNamer.drafts(for: [later, earlier])
        #expect(drafts.map(\.event) == [earlier, later])
        #expect(AlbumNamer.drafts(for: []).isEmpty)
    }

    @Test func fallsBackToTheUTCDayWhenLocalDaysAreMissing() {
        var bare = PhotoEvent(kind: .dayEvent, start: date("2026-02-14T03:00:00Z"), end: date("2026-02-14T05:00:00Z"), photoIDs: ["a"], dayCount: 1)
        bare.startDay = nil
        #expect(AlbumNamer.drafts(for: [bare])[0].title == "14 Feb 2026")
    }

    // MARK: Vocabulary

    @Test func everyStandardHolidayHasANameInBothLanguages() {
        let expected: [String: [String]] = [
            "christmas": ["Christmas", "Giáng sinh"],
            "new_year": ["New Year", "Năm mới"],
            "lunar_new_year": ["Lunar New Year", "Tết"],
            "halloween": ["Halloween", "Halloween"],
        ]
        #expect(Set(HolidayCalendar.standard.definitions.map(\.id)) == Set(expected.keys))
        for (id, names) in expected {
            #expect(AlbumLanguage.allCases.map { NameTemplates.holidayName(id, $0) } == names)
        }
    }

    @Test func everyProvisionalThemeHasANameInBothLanguages() {
        for theme in Set(LabelTaxonomy.provisional.themeByLabel.values) {
            let english = NameTemplates.themeName(theme, .english)
            let vietnamese = NameTemplates.themeName(theme, .vietnamese)
            #expect(!english.isEmpty && !english.contains("_"))
            // A missing translation would fall back to the same text as English.
            #expect(vietnamese != english, "\(theme)")
        }
    }

    @Test func countryNames() {
        #expect(NameTemplates.countryName("CN", .english) == "China")
        #expect(NameTemplates.countryName("CN", .vietnamese) == "Trung Quốc")
        #expect(NameTemplates.countryName("AU", .english) == "Australia")
        #expect(NameTemplates.countryName("AU", .vietnamese) == "Úc")
        #expect(NameTemplates.countryName("JP", .vietnamese) == "Nhật Bản")
        #expect(NameTemplates.countryName("VN", .vietnamese) == "Việt Nam")
        #expect(NameTemplates.countryName("FR", .english) == "France")
    }

    @Test func numberFormatting() {
        #expect(NameTemplates.number(0, .english) == "0")
        #expect(NameTemplates.number(999, .english) == "999")
        #expect(NameTemplates.number(1_000, .english) == "1,000")
        #expect(NameTemplates.number(1_234_567, .english) == "1,234,567")
        #expect(NameTemplates.number(1_234_567, .vietnamese) == "1.234.567")
    }
}

@Suite struct SampleLibraryTests {
    private struct Expected: Decodable {
        var kind: String
        var photoCount: Int
        var en: String
        var vi: String
        var key: String
    }

    /// The repository root, found from this file's location.
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()

    @Test func sampleLibraryProducesTheExpectedAlbums() throws {
        let fixtures = Self.root.appendingPathComponent("fixtures")
        let records = try LumiJSON.makeDecoder().decode(
            [PhotoRecord].self, from: Data(contentsOf: fixtures.appendingPathComponent("sample-library.json")))
        let expected = try JSONDecoder().decode(
            [Expected].self, from: Data(contentsOf: fixtures.appendingPathComponent("sample-library.expected.json")))

        let output = EventBuilder.build(from: records, gazetteer: try Gazetteer.loadBundled())
        let english = AlbumNamer.drafts(for: output.events, homeCountryCode: output.homeCountryCode, language: .english)
        let vietnamese = AlbumNamer.drafts(for: output.events, homeCountryCode: output.homeCountryCode, language: .vietnamese)

        #expect(output.homeCountryCode == "AU")
        #expect(english.map(\.title) == expected.map(\.en))
        #expect(vietnamese.map(\.title) == expected.map(\.vi))
        #expect(english.map(\.stableKey) == expected.map(\.key))
        #expect(vietnamese.map(\.stableKey) == expected.map(\.key))
        #expect(english.map(\.event.kind.rawValue) == expected.map(\.kind))
        #expect(english.map(\.event.photoIDs.count) == expected.map(\.photoCount))

        let used = Set(english.flatMap(\.event.photoIDs))
        #expect(!used.contains { $0.hasPrefix("screenshot") || $0.hasPrefix("lunch") || $0.hasPrefix("everyday") })
    }
}
