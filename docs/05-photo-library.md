# 05. The photo library: PhotoKit and Vision

This document describes the part of the app that talks to iOS. It was written without a Mac, so every API name follows Apple's documentation and has never been run. Uncertain points are marked "To verify".

## Access

iOS has three levels of photo library access:

| Level | What an app can do | Usable for Lumi |
|---|---|---|
| Full Access | Read every photo, create albums, add photos to albums | Yes, this is what Lumi needs |
| Limited Access | Read only the photos the user picks; cannot create or read albums | No |
| Add Only | Only add new photos | No |

Ask with `PHPhotoLibrary.requestAuthorization(for: .readWrite)`. The iOS dialog offers all three choices, so the onboarding screen has to say first: "Please choose Allow Full Access; Lumi needs to read all your photos to group them and needs permission to create albums". If the user picks Limited or denies, the app shows an explanation with a button that opens Settings; it does not try to run with insufficient access.

To verify: the exact behaviour of album creation under Limited Access on iOS 26.

## Reading metadata

`PHAsset.fetchAssets(with:)` returns every photo without loading image data. Each `PHAsset` provides:

| Property | Used for |
|---|---|
| `localIdentifier` | `PhotoRecord.id` |
| `creationDate` | `takenAt` |
| `location` | `location` (coordinates only) |
| `mediaType`, `mediaSubtypes` (has a screenshot flag) | `kind` |
| `isFavorite` | `isFavorite` |

This step is fast even on a library of tens of thousands of photos, because it only reads the Photos database. That is why M2 already has trip proposals without Vision.

The time zone at capture is not available on `PHAsset`. The plan: derive it from longitude inside `LumiCore`. Reading EXIF for the true time zone means loading image data, which is too expensive just to split days.

## Incremental scanning

After the first scan the app stores the library's change marker (`PHPhotoLibrary.currentChangeToken`) and next time calls `fetchPersistentChanges(since:)` to get exactly the photos added, edited and deleted. If the marker is too old and iOS reports it unusable, rescan metadata from scratch; stored content labels are still reused because they are keyed by `assetID`.

To verify: the signature of the persistent change API and how its expiry error is handled.

## Content analysis with Vision

For each photo without labels:

1. Get a thumbnail through `PHImageManager`, long side about 300 to 400 px, `isNetworkAccessAllowed = false`.
2. Run Vision's image classification (`ClassifyImageRequest` in the newer Swift API, or `VNClassifyImageRequest`).
3. Keep labels above the confidence threshold and store them in `AssetAnalysis.labelsData` with `analyzerVersion`.

Why thumbnails: with "Optimise iPhone Storage" on, originals live in iCloud and only thumbnails are on the device. Classifying content does not need high resolution, and not downloading originals costs the user neither mobile data nor device storage.

To verify in M4, on a real device:

- The real list of labels Vision returns (to write `LabelTaxonomy`). Get it by dumping every supported label to a file.
- Speed: how many photos per second on the repo owner's iPhone. This number decides whether the first scan takes minutes or tens of minutes, and nobody knows it yet.
- Whether thumbnails are always on the device when the original is in iCloud.
- Label quality on 300 px images compared with 600 px.

## Running a scan

- The first scan runs while the app is open, with a progress bar and an estimate of time left. The screen stays awake during the scan (`isIdleTimerDisabled`), and there is a pause button.
- Results are saved after each batch (for example 200 photos). If the app is closed midway, the next launch continues where it stopped.
- Order: newest photos first, so the user sees proposals for recent trips soonest.
- Time-and-place proposals appear right after the metadata pass; album names get richer as content labels arrive.
- Watch `ProcessInfo.thermalState`: when the device is hot, lower the number of parallel tasks or pause.
- Background scanning (BackgroundTasks) is left for after the MVP.

## Writing albums

Every write lives in `AlbumWriter`, inside `PHPhotoLibrary.shared().performChanges`:

| Task | API |
|---|---|
| Create the "Lumi" folder (once) | `PHCollectionListChangeRequest.creationRequestForCollectionList(withTitle:)` |
| Create an album | `PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle:)` |
| Put the album in the folder | `PHCollectionListChangeRequest(for:)` then `addChildCollections` |
| Add photos to an album | `PHAssetCollectionChangeRequest(for:)` then `addAssets` |
| Remove an album (undo) | `PHAssetCollectionChangeRequest.deleteAssetCollections` |

Deleting an album only deletes the list; the photos stay in the library. Lumi removes only albums whose `localIdentifier` is stored in `AlbumProposal.albumLocalID`, that is, albums it created itself.

## Tidy up: the only deletion

`PhotoTrasher` is a separate service from `AlbumWriter`, so that album code can never reach a delete call. It has one function, which runs `PHAssetChangeRequest.deleteAssets` inside `performChanges` for the asset identifiers the user ticked on the Tidy up screen.

- It is called from one place: the "Delete these instead" button on the Tidy up screen.
- iOS shows its own confirmation dialog listing the photos; if the user declines, `performChanges` fails and nothing changes. Lumi treats that as a cancel, not an error.
- Deleted photos go to Recently Deleted in Photos and can be recovered for 30 days.
- The default action on that screen stays non-destructive: gather the ticked photos into a "To tidy up" album in the Lumi folder (plain `AlbumWriter` work).

To verify on a real device: the exact wording and behaviour of the system dialog, the error returned on decline, and whether deleting a photo that is in iCloud Shared Library behaves differently.

Before writing, `AlbumWriter` checks that the "Lumi" folder still exists (the user may have deleted it in Photos) and recreates it if needed.

The app registers a `PHPhotoLibraryChangeObserver` to learn when the user deletes or renames an album in Photos, and updates `AlbumProposal` to match.

Albums Lumi creates are ordinary Photos albums, so with iCloud Photos on they sync to iPad and Mac by themselves.

## What iOS does not allow

- **The People section of Photos.** There is no public API to read the names or face groups Photos has built. Vision can detect "there is a face" but cannot attach an identity.
- **Memories and other collections Photos builds itself.** To verify: whether PhotoKit on iOS 26 still exposes "moment"-style collections; this document assumes not and does its own grouping.
- **Captions the user typed in Photos.** To verify: whether PhotoKit can read them; if so they are a very good naming signal.
- **Reordering an album or choosing its cover photo** as Lumi sees fit: to verify which APIs are still usable.

## Place names without the network

Apple's service for turning coordinates into place names has to call Apple's servers and is rate-limited, which does not suit looking up tens of thousands of photos and contradicts the "no network" decision. Lumi bundles the GeoNames city table (the set of cities with 15,000 or more people, a few tens of thousands of rows, a few MB) in `LumiCore`.

- Licence: Creative Commons Attribution 4.0. GeoNames must be credited on the app's About screen.
- Consequence: place names are specific to the city or town, not to a street or landmark ("the Great Wall"). That is enough for an album name.
- The bundled table has 34,006 places and is about 1.7 MB. It does not include small suburbs: Bondi, for example, is below the 15,000 threshold, so photos there resolve to a larger neighbour or to Sydney. Switching to the GeoNames `cities5000` set (about 69,000 places) would add most suburbs at roughly twice the size; `tools/build_cities.py` accepts either file.
- Source and licence details are in `NOTICE.md`.
- If landmark-level names are wanted later, lookup through Apple could be offered as an opt-in setting, and that would be a new decision needing the repo owner's agreement.
