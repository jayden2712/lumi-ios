# CLAUDE.md

Guidance for coding agents working in the Lumi repo (an iOS app that organises a photo library). Read `README.md` first, then the documents in `docs/` that relate to the task at hand.

## Language

Write everything that belongs to the repo in English: documents, code, identifiers, comments, commit messages, pull request titles and descriptions. Vietnamese appears only as product content, such as the Vietnamese localisation and Vietnamese album name templates.

## Stack

- Swift 6.2, strict concurrency. iOS 26 is the minimum deployment target.
- SwiftUI + Observation (`@Observable`), SwiftData, PhotoKit (`Photos`, `PhotosUI`), Vision.
- No third-party libraries without the repo owner's agreement. No backend, no network calls.

## Architecture boundaries (do not break)

- `Packages/LumiCore` only does `import Foundation`. No SwiftUI, SwiftData, Photos, Vision or CoreLocation. All pure logic (event grouping, trip detection, place lookup, holidays, naming) lives here and must have unit tests.
- `LumiCore` does not know `PHAsset`. The service layer converts a `PHAsset` into a `PhotoRecord` (a value type) before handing it to the core.
- Views do not call system frameworks directly. A view talks to its feature's `@Observable` model; the model talks to services through the protocols in `Lumi/Services/`.
- Every write to the photo library goes through `AlbumWriter`, with one exception: `PhotoTrasher` (below). Do not call `PHPhotoLibrary.performChanges` anywhere else.
- `AlbumWriter` does four things only: create the "Lumi" folder, create an album, add photos to an album Lumi created, and remove an album Lumi created. It has no function that deletes a photo, edits a photo, or touches an album that is not Lumi's.
- `PhotoTrasher` is the only code that may delete photos. It deletes exactly the photos the user ticked on the Tidy up screen, after the user pressed the delete button there and confirmed in the iOS system dialog. Nothing else calls it: no scan, no background task, no default. See "Tidy up" in `docs/05-photo-library.md`.
- Do not create an album before the user has approved the matching proposal.

## Code conventions

- One directory per feature: `Features/<Name>/<Name>View.swift`, `<Name>Model.swift`. Files under 400 lines, functions under 50 lines.
- Colours, fonts, spacing and motion come from `DesignSystem/`, which implements `DESIGN.md`. No hard-coded hex values or numbers in views.
- Display strings use a String Catalog (`Localizable.xcstrings`), with English as the base and Vietnamese as a translation. Album names are generated in the language the user picks in the app.
- Handle errors explicitly: no `try?` swallowing errors in the service layer. If scanning fails on one photo, record it and continue; do not stop the whole scan.
- Test with Swift Testing (`@Test`, `#expect`). Write tests first for everything in `LumiCore`. Fixtures live in `fixtures/`.
- Algorithm thresholds (distances, time gaps, minimum photo counts) live in `GroupingConfig`, not scattered through the code.

## Design skills

`.claude/skills/` holds third-party agent skills, vendored unchanged from their upstream repositories (sources and commits are pinned in `skills-lock.json`). Do not edit them by hand.

- `design-dna` and `motion-design` apply to Lumi: use them for mockups, `DESIGN.md` and the motion spec.
- `gsap-*` and `threejs-*` are for web pages. They apply to HTML mockups, prototypes and a future landing page, never to the SwiftUI app, which takes no third-party libraries.

## Commands

```bash
swift test --package-path Packages/LumiCore
```

```bash
swift run --package-path Packages/LumiCore lumi-preview fixtures/sample-library.json
```

```bash
xcodebuild test -scheme Lumi -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Simulator names change with the Xcode version; run `xcrun simctl list devices` to get the right one.

## Verify instead of trusting the documents

The documents in `docs/` were written without a Mac, and the Swift snippets are sketches that have never been compiled. Before using a PhotoKit, Vision or BackgroundTasks API, check its signature against current Apple documentation and fix the document if it differs. Points already known to be uncertain are marked "To verify" in `docs/05-photo-library.md`. The Simulator has only a few sample photos: test scanning and album creation on a real device.

## Do not

- Do not edit, hide or move the user's photos. No exceptions.
- Do not delete a photo on Lumi's own initiative. The only deletion is the opt-in Tidy up action described above, which the repo owner approved on 2026-11-30.
- Do not send photos, thumbnails, coordinates or content labels off the device. Do not add accounts, analytics, or any network call.
- Do not download originals from iCloud for analysis (`isNetworkAccessAllowed = false`).
- Do not try to identify who a person in a photo is.
