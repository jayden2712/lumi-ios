# 02. Architecture

## Overview

```mermaid
flowchart LR
  PL[(Photo library<br/>PhotoKit)] --> SC[LibraryScanner]
  SC -->|thumbnails| VA[ContentAnalyzer<br/>Vision]
  SC --> AS[(AssetAnalysis<br/>SwiftData)]
  VA --> AS
  AS -->|PhotoRecord| CORE[LumiCore<br/>grouping + naming]
  CORE --> PR[(AlbumProposal<br/>SwiftData)]
  PR --> UI[Proposal review]
  UI -->|user approves| AW[AlbumWriter]
  AW --> PL
```

Data flows one way: read photos, analyse, store the analysis, compute proposals, the user approves, write albums. The only place that writes back to the photo library is `AlbumWriter`.

The per-photo analysis is stored (`AssetAnalysis`) because it is the slow part. Grouping and naming are fast, so changing a threshold or fixing the algorithm only requires re-running `LumiCore` over stored data, not rescanning photos.

## Layers

| Layer | Where | Depends on | Contents |
|---|---|---|---|
| Core | `Packages/LumiCore` | Foundation | `PhotoRecord`, event grouping, trip detection, place lookup, holidays, naming |
| Persistence | `Lumi/Persistence` | SwiftData, Core | `@Model` types, `ModelContainer`, stores |
| Services | `Lumi/Services` | Photos, Vision, Core | Protocols + real implementations + fakes for tests and previews |
| Features | `Lumi/Features` | SwiftUI, Services | Screens and `@Observable` models |
| DesignSystem | `Lumi/DesignSystem` | SwiftUI | Tokens, fonts, shared components |

Dependencies only point downward: Features → Services → Persistence → Core. Core knows nothing about the layers above, including `PHAsset` and `CLLocation`.

## Target directory tree

```
lumi-ios/
├─ README.md  CLAUDE.md  DESIGN.md
├─ docs/  design/  fixtures/
├─ Lumi.xcodeproj
├─ Packages/
│  └─ LumiCore/
│     ├─ Package.swift
│     ├─ Sources/LumiCore/
│     │  ├─ Model/      PhotoRecord.swift  GeoPoint.swift  PhotoEvent.swift
│     │  │              AlbumDraft.swift  GroupingConfig.swift
│     │  ├─ Geo/        Distance.swift  Gazetteer.swift  HomeDetector.swift
│     │  ├─ Grouping/   TripSegmenter.swift  DayEventSegmenter.swift
│     │  │              EventBuilder.swift
│     │  ├─ Calendar/   HolidayCalendar.swift  LunarNewYearTable.swift
│     │  ├─ Content/    ThemeResolver.swift  LabelTaxonomy.swift
│     │  ├─ Naming/     AlbumNamer.swift  NameTemplates.swift
│     │  └─ Resources/  cities.tsv  (GeoNames, CC BY 4.0)
│     └─ Tests/LumiCoreTests/
├─ Lumi/                       (app target)
│  ├─ LumiApp.swift
│  ├─ Persistence/   Models/  AppContainer.swift  AnalysisStore.swift
│  │                 ProposalStore.swift
│  ├─ Services/      PhotoLibraryService.swift  LibraryScanner.swift
│  │                 ContentAnalyzer.swift  ProposalEngine.swift
│  │                 AlbumWriter.swift
│  ├─ Features/      Onboarding/  Scan/  Proposals/  ProposalDetail/
│  │                 Albums/  Settings/
│  ├─ DesignSystem/  Tokens.swift  Typography.swift  Components/
│  └─ Resources/     Assets.xcassets  Localizable.xcstrings
└─ LumiTests/  LumiUITests/
```

## Service protocols (sketch, not compiled)

```swift
protocol PhotoLibraryService: Sendable {
    func authorizationStatus() -> LibraryAccess          // .notDetermined, .full, .limited, .denied
    func requestFullAccess() async -> LibraryAccess
    func assetCount() async -> Int
    func records(changedSince token: Data?) async throws -> LibraryDelta   // new photos, deleted photos, new token
    func thumbnail(for assetID: String, side: Int) async throws -> CGImage
}

protocol ContentAnalyzer: Sendable {
    var version: Int { get }                              // bumped when the analysis changes, so stale photos can be rescanned
    func labels(for image: CGImage) async throws -> [ContentLabel]
}

protocol AlbumWriter: Sendable {
    func createAlbum(title: String, assetIDs: [String]) async throws -> String   // returns the album's localIdentifier
    func addAssets(_ assetIDs: [String], toAlbum albumID: String) async throws
    func removeAlbum(_ albumID: String) async throws      // Lumi's own albums only; never deletes photos
}

protocol PhotoTrasher: Sendable {
    func deletePhotos(_ assetIDs: [String]) async throws   // Tidy up only; iOS shows its own confirmation dialog
}
```

`ProposalEngine` is the glue: it reads `AssetAnalysis` from the store, converts it to `[PhotoRecord]`, calls `LumiCore.EventBuilder` and `AlbumNamer`, then reconciles the result with existing `AlbumProposal` rows (see "Stability across scans" in [04-grouping-and-naming.md](04-grouping-and-naming.md)).

## State and navigation

- Each feature has one `@Observable @MainActor final class <Name>Model`. The view holds the model in `@State` and receives services through `@Environment`.
- The root is a `TabView` with 3 tabs: Proposals, Albums, Settings. Onboarding and the first scan are a `.fullScreenCover` on top.
- A proposal's detail is pushed on a `NavigationStack`; renaming uses a `.sheet`.

## Concurrency

- UI and models: `@MainActor`.
- `LibraryScanner` is an `actor` with its own `ModelContext` (`@ModelActor`). It reports progress through an `AsyncStream<ScanProgress>`.
- Vision analysis runs in batches with a cap on parallel tasks (start with 4) so the device does not overheat or run out of memory.
- A scan can be cancelled (`Task` cancellation) and saves after each batch, so cancelling loses nothing already done.
- Every type in `LumiCore` is a `Sendable` `struct` or `enum`. `EventBuilder` is a pure function: same input, same output.

## Privacy

- Info.plist declares `NSPhotoLibraryUsageDescription` with an honest explanation: read photos to group them, create albums, and delete only the photos the user picks in Tidy up.
- The app needs no network entitlement. The privacy manifest declares "no data collected".
- The city table ships inside the app, so turning coordinates into place names calls no service.
