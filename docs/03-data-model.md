# 03. Data model

There are two layers of data. The value types in `LumiCore` are what the algorithm works on; the SwiftData `@Model` types are what the app saves to disk. The service layer converts between them.

## Value types in LumiCore (sketch, not compiled)

```swift
public struct GeoPoint: Sendable, Hashable, Codable {
    public var latitude: Double
    public var longitude: Double
}

public struct ContentLabel: Sendable, Hashable, Codable {
    public var identifier: String     // a Vision label, for example "beach"
    public var confidence: Double     // 0...1
}

public struct PhotoRecord: Sendable, Hashable, Codable, Identifiable {
    public var id: String             // PHAsset.localIdentifier; the core treats it as an opaque string
    public var takenAt: Date
    public var utcOffsetSeconds: Int? // time zone at capture if known, to compute the local "day"
    public var location: GeoPoint?
    public var labels: [ContentLabel]
    public var kind: Kind             // .photo, .video, .screenshot
    public var isFavorite: Bool
}

public struct PhotoEvent: Sendable, Hashable, Codable {
    public var kind: Kind             // .trip, .holiday, .dayEvent
    public var start: Date
    public var end: Date
    public var photoIDs: [String]
    public var places: [Place]        // cities and countries present, ordered by photo count
    public var holiday: Holiday?
    public var themes: [Theme]        // dominant content themes, may be empty
    public var distanceFromHomeKm: Double?
    public var confidence: Double     // 0...1, used for ordering and filtering
}

public struct AlbumDraft: Sendable, Hashable, Codable {
    public var stableKey: String      // see "Stability across scans" in document 04
    public var title: String
    public var reason: String         // the explanation shown to the user
    public var event: PhotoEvent
}
```

Notes:

- `takenAt` is an absolute instant. Which "day" a photo taken at 23:30 in Beijing belongs to depends on the time zone where it was taken. When PhotoKit gives no time zone, the core derives one from the photo's longitude (accurate enough for splitting days) or falls back to the home time zone.
- Coordinates use `Double`. Unlike money in Nagi, floating-point error does no harm here.
- Every type is `Codable` so fixtures are JSON files read straight into tests.

## SwiftData schema

Same conventions as Nagi even though no sync is planned: no `@Attribute(.unique)`, every property has a default value or is optional. Schema name: `LumiSchemaV1`.

### AssetAnalysis

One row per scanned photo. This is a cache: if lost, it can be rebuilt by scanning.

| Property | Type | Meaning |
|---|---|---|
| `assetID` | `String` | `PHAsset.localIdentifier` |
| `takenAt` | `Date?` | Capture date |
| `utcOffsetSeconds` | `Int?` | Time zone at capture if known |
| `latitude`, `longitude` | `Double?` | Coordinates, nil if the photo has none |
| `kindRaw` | `String` | photo / video / screenshot |
| `isFavorite` | `Bool` | |
| `labelsData` | `Data?` | `[ContentLabel]` encoded as JSON; nil means content has not been analysed yet |
| `analyzerVersion` | `Int` | Version of the `ContentAnalyzer` that produced `labelsData` |
| `scannedAt` | `Date` | |

Metadata (date, coordinates) is very fast to read, so it is stored in the first pass. Content labels are slower and are filled in afterwards; that is how M2 gets time-and-place proposals before M4 adds content.

### AlbumProposal

| Property | Type | Meaning |
|---|---|---|
| `stableKey` | `String` | Key that identifies the event across scans |
| `kindRaw` | `String` | trip / holiday / dayEvent |
| `suggestedTitle` | `String` | Name produced by `AlbumNamer` |
| `customTitle` | `String?` | Name edited by the user; always wins when present |
| `reason` | `String` | The explanation |
| `start`, `end` | `Date` | |
| `assetIDsData` | `Data` | The proposed photos |
| `excludedAssetIDsData` | `Data?` | Photos the user removed; later scans do not add them back |
| `statusRaw` | `String` | proposed / created / dismissed |
| `albumLocalID` | `String?` | The matching album in Photos, once created |
| `confidence` | `Double` | |
| `createdAt`, `updatedAt` | `Date` | |

### AppSettings

A single row.

| Property | Type | Meaning |
|---|---|---|
| `homeLatitude`, `homeLongitude` | `Double?` | Home, guessed by the app and confirmed by the user |
| `homeConfirmed` | `Bool` | |
| `albumLanguage` | `String` | "en" or "vi" |
| `lumiFolderLocalID` | `String?` | The "Lumi" folder in Photos |
| `libraryChangeToken` | `Data?` | Marker so the next scan asks PhotoKit only for changes |

## Rules

- `dismissed` is the user's decision: later scans do not re-propose an event with the same `stableKey`.
- If the user deletes an album in Photos, the matching proposal moves to `dismissed` and is not recreated.
- When a photo is deleted from the library, its `AssetAnalysis` row is deleted and it is removed from every list.
- A `localIdentifier` only means something on one device. On a new device Lumi scans from scratch; albums already created remain because they belong to Photos (and follow iCloud Photos if it is on).
