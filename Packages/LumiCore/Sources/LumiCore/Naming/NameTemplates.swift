import Foundation

/// The languages album names can be generated in.
public enum AlbumLanguage: String, Sendable, Hashable, Codable, CaseIterable {
    case english = "en"
    case vietnamese = "vi"
}

/// Words and formats used to build album names. Everything language-specific
/// about naming lives here.
enum NameTemplates {
    // MARK: Vocabulary

    private static let holidayNames: [String: [AlbumLanguage: String]] = [
        "christmas": [.english: "Christmas", .vietnamese: "Giáng sinh"],
        "new_year": [.english: "New Year", .vietnamese: "Năm mới"],
        "lunar_new_year": [.english: "Lunar New Year", .vietnamese: "Tết"],
        "halloween": [.english: "Halloween", .vietnamese: "Halloween"],
    ]

    private static let themeNames: [String: [AlbumLanguage: String]] = [
        "beach": [.english: "Beach", .vietnamese: "Bãi biển"],
        "snow": [.english: "Snow", .vietnamese: "Tuyết"],
        "food": [.english: "Food", .vietnamese: "Đồ ăn"],
        "birthday": [.english: "Birthday party", .vietnamese: "Tiệc sinh nhật"],
        "wedding": [.english: "Wedding", .vietnamese: "Đám cưới"],
        "hiking": [.english: "Hiking", .vietnamese: "Leo núi"],
        "pets": [.english: "Pets", .vietnamese: "Thú cưng"],
        "concert": [.english: "Concert", .vietnamese: "Hoà nhạc"],
    ]

    /// Country names where the system's wording is not what people say in an
    /// album title, for example "China mainland".
    private static let countryOverrides: [String: [AlbumLanguage: String]] = [
        "AU": [.vietnamese: "Úc"],
        "CN": [.english: "China", .vietnamese: "Trung Quốc"],
        "GB": [.english: "UK", .vietnamese: "Anh"],
        "US": [.english: "USA", .vietnamese: "Mỹ"],
    ]

    private static let englishMonths = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    static func holidayName(_ id: String, _ language: AlbumLanguage) -> String {
        holidayNames[id]?[language] ?? fallbackName(id)
    }

    static func themeName(_ id: String, _ language: AlbumLanguage) -> String {
        themeNames[id]?[language] ?? fallbackName(id)
    }

    static func countryName(_ code: String, _ language: AlbumLanguage) -> String {
        if let override = countryOverrides[code]?[language] { return override }
        return Locale(identifier: language.rawValue).localizedString(forRegionCode: code) ?? code
    }

    /// "mid_autumn" becomes "Mid autumn" when no translation is known.
    private static func fallbackName(_ id: String) -> String {
        let words = id.replacingOccurrences(of: "_", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }

    // MARK: Dates and numbers

    /// "Oct 2026" or "10/2026".
    static func month(_ date: CivilDate, _ language: AlbumLanguage) -> String {
        switch language {
        case .english: "\(englishMonths[date.month - 1]) \(date.year)"
        case .vietnamese: "\(pad(date.month))/\(date.year)"
        }
    }

    /// "14 Feb 2026" or "14/02/2026".
    static func day(_ date: CivilDate, _ language: AlbumLanguage) -> String {
        switch language {
        case .english: "\(date.day) \(englishMonths[date.month - 1]) \(date.year)"
        case .vietnamese: "\(pad(date.day))/\(pad(date.month))/\(date.year)"
        }
    }

    /// "20 Mar" or "20/03", for telling two same-named albums apart.
    static func shortDay(_ date: CivilDate, _ language: AlbumLanguage) -> String {
        switch language {
        case .english: "\(date.day) \(englishMonths[date.month - 1])"
        case .vietnamese: "\(pad(date.day))/\(pad(date.month))"
        }
    }

    /// 8900 becomes "8,900" or "8.900".
    static func number(_ value: Int, _ language: AlbumLanguage) -> String {
        let separator: Character = language == .english ? "," : "."
        var result = ""
        for (index, digit) in String(abs(value)).reversed().enumerated() {
            if index > 0, index % 3 == 0 { result.append(separator) }
            result.append(digit)
        }
        return (value < 0 ? "-" : "") + String(result.reversed())
    }

    private static func pad(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    // MARK: Titles

    static func holidayTitle(holiday: String, year: Int, place: String?, _ language: AlbumLanguage) -> String {
        let name = holidayName(holiday, language)
        // Tết reads naturally with the year first: "Tết 2026 ở Việt Nam".
        let yearFirst = holiday == "lunar_new_year"
        switch (language, place) {
        case (_, nil): return "\(name) \(year)"
        case let (.english, place?): return yearFirst ? "\(name) \(year) in \(place)" : "\(name) in \(place) \(year)"
        case let (.vietnamese, place?): return yearFirst ? "\(name) \(year) ở \(place)" : "\(name) ở \(place) \(year)"
        }
    }

    static func tripTitle(place: String?, start: CivilDate, end: CivilDate, _ language: AlbumLanguage) -> String {
        let sameMonth = (start.year, start.month) == (end.year, end.month)
        switch language {
        case .english:
            let subject = place.map { "\($0) trip" } ?? "Trip"
            return sameMonth
                ? "\(subject), \(month(start, language))"
                : "\(subject), \(month(start, language)) to \(month(end, language))"
        case .vietnamese:
            let subject = place.map { "Chuyến đi \($0)" } ?? "Chuyến đi"
            return sameMonth
                ? "\(subject) \(month(start, language))"
                : "\(subject) \(month(start, language)) đến \(month(end, language))"
        }
    }

    static func dayEventTitle(theme: String?, place: String?, on date: CivilDate, _ language: AlbumLanguage) -> String {
        let when = day(date, language)
        switch (theme, place) {
        case let (theme?, place?):
            return language == .english ? "\(theme) at \(place), \(when)" : "\(theme) ở \(place), \(when)"
        case let (theme?, nil):
            return "\(theme), \(when)"
        case let (nil, place?):
            return "\(place), \(when)"
        case (nil, nil):
            return language == .english ? when : "Ngày \(when)"
        }
    }

    static func joined(_ first: String, _ second: String, _ language: AlbumLanguage) -> String {
        language == .english ? "\(first) and \(second)" : "\(first) và \(second)"
    }

    static func disambiguated(_ title: String, start: CivilDate, _ language: AlbumLanguage) -> String {
        language == .english
            ? "\(title) (from \(shortDay(start, language)))"
            : "\(title) (từ \(shortDay(start, language)))"
    }

    // MARK: Reasons

    static func tripReason(photos: Int, days: Int, distanceKm: Double?, _ language: AlbumLanguage) -> String {
        var text: String
        switch language {
        case .english:
            text = "\(number(photos, language)) \(photos == 1 ? "photo" : "photos") over \(days) \(days == 1 ? "day" : "days")"
        case .vietnamese:
            text = "\(number(photos, language)) ảnh trong \(days) ngày"
        }
        if let distanceKm {
            let rounded = roundedDistance(distanceKm)
            text += language == .english
                ? ", \(number(rounded, language)) km from home"
                : ", cách nhà \(number(rounded, language)) km"
        }
        return text
    }

    static func datedReason(photos: Int, start: CivilDate, end: CivilDate, _ language: AlbumLanguage) -> String {
        let count = number(photos, language)
        switch language {
        case .english:
            let noun = photos == 1 ? "photo" : "photos"
            return start == end
                ? "\(count) \(noun) on \(day(start, language))"
                : "\(count) \(noun) from \(day(start, language)) to \(day(end, language))"
        case .vietnamese:
            return start == end
                ? "\(count) ảnh ngày \(day(start, language))"
                : "\(count) ảnh từ \(day(start, language)) đến \(day(end, language))"
        }
    }

    /// Nearest 100 km for long distances, nearest 10 km otherwise.
    private static func roundedDistance(_ km: Double) -> Int {
        let step = km >= 1000 ? 100.0 : 10.0
        return Int((km / step).rounded() * step)
    }
}
