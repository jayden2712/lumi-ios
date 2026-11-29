import Foundation
import LumiCore

// Prints the albums Lumi would propose for a JSON file of photo records.
//
//   lumi-preview <library.json> [--language en|vi] [--home <lat>,<lon>]
//
// The file holds an array of PhotoRecord values with ISO 8601 dates; see
// fixtures/sample-library.json. No images are read.

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let usage = "Usage: lumi-preview <library.json> [--language en|vi] [--home <lat>,<lon>]"

var path: String?
var language = AlbumLanguage.english
var home: GeoPoint?
var arguments = Array(CommandLine.arguments.dropFirst())
while !arguments.isEmpty {
    let argument = arguments.removeFirst()
    switch argument {
    case "--language":
        guard !arguments.isEmpty, let value = AlbumLanguage(rawValue: arguments.removeFirst()) else {
            fail("--language takes en or vi.\n\(usage)")
        }
        language = value
    case "--home":
        guard !arguments.isEmpty else { fail("--home takes <lat>,<lon>.\n\(usage)") }
        let parts = arguments.removeFirst().split(separator: ",").compactMap { Double($0) }
        guard parts.count == 2 else { fail("--home takes <lat>,<lon>.\n\(usage)") }
        home = GeoPoint(latitude: parts[0], longitude: parts[1])
    case "-h", "--help":
        print(usage)
        exit(0)
    default:
        guard path == nil, !argument.hasPrefix("--") else { fail("Unexpected argument: \(argument)\n\(usage)") }
        path = argument
    }
}
guard let path else { fail(usage) }

let records: [PhotoRecord]
do {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    records = try LumiJSON.makeDecoder().decode([PhotoRecord].self, from: data)
} catch {
    fail("Could not read \(path): \(error)")
}

let gazetteer: Gazetteer
do {
    gazetteer = try Gazetteer.loadBundled()
} catch {
    fail("Could not load the bundled city table: \(error)")
}

let output = EventBuilder.build(from: records, home: home, gazetteer: gazetteer)
let drafts = AlbumNamer.drafts(for: output.events, homeCountryCode: output.homeCountryCode, language: language)

print("\(records.count) records, \(drafts.count) proposed albums")
if let detected = output.home {
    let city = gazetteer.largestCity(near: detected, withinKm: 30)?.name ?? "unknown place"
    let source = home == nil ? "detected" : "given"
    print("Home (\(source)): near \(city) [\(output.homeCountryCode ?? "??")]")
} else {
    print("Home: unknown (no photo has a location)")
}
print("")

for draft in drafts.sorted(by: { $0.event.confidence > $1.event.confidence }) {
    let score = Int((draft.event.confidence * 100).rounded())
    print("\(draft.title)")
    print("    \(draft.reason)")
    print("    \(draft.event.kind.rawValue), confidence \(score)%, key \(draft.stableKey)")
}
