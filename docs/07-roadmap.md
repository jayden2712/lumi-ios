# 07. Roadmap

Each milestone ends with something that runs. Work in order; do not open a milestone before the previous one meets its criteria.

Estimates are in focused work sessions (about 3 hours) with a coding agent helping. They are guesses for ordering the work and have not been verified.

| Milestone | Result | Needs a Mac | Estimate |
|---|---|---|---|
| M1 | `LumiCore` logic complete, tests green | No | 4 to 5 sessions |
| D1 | Screen mockups, `DESIGN.md`, logo | No | 2 to 3 sessions |
| M0 | Project runs on an iPhone, directory skeleton, CI tests | Yes | 1 session |
| M2 | Read the library, time-and-place proposals (no album creation yet) | Yes | 3 to 4 sessions |
| M3 | Review proposals and create real albums, undo, incremental scan | Yes | 3 sessions |
| M4 | Content understanding with Vision, album names with themes and holidays | Yes | 3 to 4 sessions |
| M5 | Polish, onboarding, TestFlight for friends and family. **End of MVP** | Yes | 2 to 3 sessions |

Because there is no Mac yet, the actual order is **M1, D1**, then M0 once a machine is available. M1 and D1 are independent and can run in parallel.

## M1. LumiCore (doable on Windows)

Write tests first, taking cases from `fixtures/`. The case list is at the end of [04-grouping-and-naming.md](04-grouping-and-naming.md).

- [x] `Package.swift`, one sample test, GitHub Actions running `swift test` on Linux or Windows.
- [x] `GeoPoint`, `Distance` (haversine), `PhotoRecord`, `GroupingConfig`.
- [x] `Gazetteer`: load the city table, grid index, nearest-city lookup. Include the script that builds `cities.tsv` from GeoNames data.
- [x] `HomeDetector`.
- [x] `TripSegmenter`, including absorbing photos without coordinates.
- [x] `DayEventSegmenter`.
- [x] `HolidayCalendar`, `LunarNewYearTable`.
- [x] `LabelTaxonomy` (provisional, with assumed labels), `ThemeResolver`.
- [x] `EventBuilder`: chain the steps, compute `confidence`, produce `stableKey`.
- [x] `AlbumNamer` in English and Vietnamese, with duplicate-name handling.
- [x] A small command-line tool, `lumi-preview`: read a JSON file of `[PhotoRecord]` and print the proposed albums. Used to eyeball results.

Done when: every fixture case passes; LumiCore coverage is at least 90%; 50,000 records are processed within a few seconds.

Status (29 November 2026): done. 171 tests pass on Linux in CI, line coverage of `LumiCore` is 98.5%, and 50,000 records build in about one second. Not yet run on Windows itself. The fixture cases are written as tests; `fixtures/sample-library.json` adds one end-to-end library with its expected albums. Case 8 (stable keys after adding photos) is covered at the naming level.

One optional task well worth doing in this milestone: export the metadata of the repo owner's real photo library (dates and coordinates, no images) to JSON and run `lumi-preview` on it. On Windows it can come from the photo copies in iCloud for Windows or from photos copied over a cable, reading EXIF with a script. The result shows whether the default thresholds fit real shooting habits before a single line of iOS code is written. That JSON file contains the home coordinates, so it is not committed to the repo.

## D1. Design (doable on Windows)

- [ ] Mockups of the screens in [06-screens.md](06-screens.md): Onboarding, Scan, Proposals, Proposal detail, Albums, Settings.
<<<<<<< Updated upstream
- [x] `DESIGN.md`: colours (dark, light), type, spacing, components, motion.
- [ ] Logo and app icon.
=======
- [ ] `DESIGN.md`: colours (light, dark), type, spacing, components.
- [x] Logo and app icon (`design/logo/`).
>>>>>>> Stashed changes

Done when: the repo owner approves the mockups; `DESIGN.md` is complete enough that M2 can be coded without guessing.

## M0. Project skeleton (needs a Mac)

- [ ] Create the Xcode project `Lumi` (iOS App, SwiftUI, SwiftData), deployment target iOS 26, Swift 6 language mode, strict concurrency `complete`.
- [ ] Bundle id `com.<you>.lumi`.
- [ ] Add the local package `Packages/LumiCore` to the app target.
- [ ] Build the directory tree from [02-architecture.md](02-architecture.md).
- [ ] `NSPhotoLibraryUsageDescription` in Info.plist.
- [ ] App icon.
- [ ] GitHub Actions (macOS runner): add `xcodebuild test`.

Done when: an empty app runs on a real iPhone, shows the photo permission dialog and prints the number of photos in the library.

## M2. Read the library and propose

- [ ] `DesignSystem` following `DESIGN.md`, the components at the end of [06-screens.md](06-screens.md).
- [ ] Schema `LumiSchemaV1`, `AppContainer`, `AnalysisStore`, `ProposalStore`.
- [ ] `PhotoLibraryService`: access, metadata reading, thumbnails.
- [ ] `LibraryScanner` phase one (metadata), with progress, cancel and resume.
- [ ] `ProposalEngine` calling `LumiCore`.
- [ ] `LumiCore`: circle packing for the album circle (`CircleLayout`), loose-photo sorting (`LooseSorter`), both with unit tests.
- [ ] Scan screen, home confirmation, Proposals tab (album circle with pinch, drag and tap), Proposal detail (view only), Loose photos (view only).
- [ ] Run on the real library, tune the thresholds in `GroupingConfig`, and record the chosen values and reasons in document 04.

Done when: on the repo owner's iPhone, every big trip the owner remembers appears in the list with the right place and month in its name.

## M3. Create albums

- [ ] `AlbumWriter`: the "Lumi" folder, create album, add photos, remove album.
- [ ] Actions on a proposal: create, rename, remove photos, merge, dismiss, undo.
- [ ] Albums tab.
- [ ] Loose photos actions: add to an album, gather by season.
- [ ] Tidy up, part one: screenshots (from asset metadata), gather into "To tidy up", and `PhotoTrasher` for the opt-in delete.
- [ ] Incremental scan using the library change marker; new photos go into existing albums.
- [ ] `PHPhotoLibraryChangeObserver`: keep up when the user deletes or renames an album in Photos.
- [ ] Manual test on a real device following a script: create, undo, delete an album in Photos, delete the Lumi folder, rescan.

Done when: 10 albums are created from proposals and visible in Photos; all are removed; the library's photo count is the same before and after. Separately, deleting 3 test screenshots through Tidy up shows the iOS dialog and moves exactly those 3 to Recently Deleted.

## M4. Understand content

- [ ] Dump Vision's real label list, write the official `LabelTaxonomy`, update document 04.
- [ ] `ContentAnalyzer` using Vision on thumbnails; measure speed and record it in document 05.
- [ ] `LibraryScanner` phase two (content), batched, with thermal control.
- [ ] Album names carry themes; holidays gain confidence from content.
- [ ] Settings: holiday toggles, detail-level slider.
- [ ] Tidy up, part two: near-duplicate sets with a best shot (to verify: Vision feature prints on thumbnails).

Done when: a Christmas album and at least one themed album (beach, snow, birthday) are proposed correctly on the real library.

## M5. Polish and TestFlight

- [ ] Full onboarding, including the insufficient-access states.
- [ ] Vietnamese translation of the whole interface.
- [ ] Empty states, errors, very small and very large libraries.
- [ ] Privacy manifest, privacy description in App Store Connect.
- [ ] Enrol in the Apple Developer Program, upload a build to TestFlight, invite friends and family.
- [ ] Collect feedback: which album names are wrong, which events are missed or fragmented.

Done when: at least two people other than the repo owner install through TestFlight and create an album on their own device.

## Known risks

| Risk | Impact | Mitigation |
|---|---|---|
| Default thresholds do not fit real shooting habits | Fragmented or missing proposals | Run `lumi-preview` on real metadata in M1; tune in M2 |
| Vision is slow on a large library | The first scan takes too long | Time-and-place proposals come first; content is filled in later |
| Vision labels are not specific enough for themes | Album names are less appealing | Names are still correct from place and date; consider Foundation Models after the MVP |
| Many photos have no GPS | Trips are missed | Absorb photos by time; let the user merge by hand |
| App Review asks why Full Access is needed | Slower route to public TestFlight | A clear explanation in onboarding and in the reviewer notes |
| PhotoKit APIs differ from these documents | Design changes | Verify each "To verify" point in M0 and M2 |
