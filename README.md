# Lumi

An iPhone app that organises your photo library. Lumi reads your photos, recognises each trip and special occasion, and proposes ready-named albums such as "China trip, Oct 2026" or "Christmas in Australia 2026". You approve, Lumi creates the album. Everything is processed on the device.

> Lumi comes from "lumen", meaning light: the thing a photo is made of, and also what the app does to your library, showing clearly what is where.

This repo holds the design documents and `LumiCore`, the pure grouping and naming logic with its tests. There is no iOS app yet. It follows the approach of the `nagi-ios` repo: settle decisions on paper first, write the pure logic so it runs on Windows, then open Xcode once a Mac is available and build along the roadmap without re-deciding anything.

## Decisions made (29 Nov 2026)

| Topic | Decision | Reason |
|---|---|---|
| Platform | iOS 26 and later, native SwiftUI | Needs PhotoKit, Vision, SwiftData; same stack as Nagi |
| Users | The repo owner first, then a few friends and family through TestFlight | Not commercial yet; the architecture keeps the App Store path open |
| Photo processing | 100% on device | Photos are the most private data on a phone; no cost, no server |
| Data safety | Create albums and add photos to albums. Never edit or move a photo. Delete only the photos the user ticked on the Tidy up screen, after an iOS confirmation | An album in Photos is only a list of references, so album work can be undone; deleted photos stay in Recently Deleted for 30 days |
| Who decides | Lumi proposes, the user approves, and only then is an album created | Automatic, but never presumptuous |
| Where albums go | All inside one folder named "Lumi" in the Photos app | Never mixed with albums you made yourself; to drop Lumi's work, delete one folder |
| Place names | Looked up in a city table bundled with the app (GeoNames) | No network, photo coordinates never leave the device, testable on Windows |
| Storage | SwiftData, local, no sync | PhotoKit's photo identifiers only mean something on one device |
| Backend | None | No accounts, no server, no network |

## Limits to know up front

1. **Full library access is required.** In "Limited Access" mode iOS does not let an app create albums. Lumi explains this before asking for permission.
2. **Places come from a photo's GPS, not from its content.** The device cannot look at a photo and know it is China. Photos without coordinates (received through messaging apps, screenshots) can only be grouped by time.
3. **No grouping by person.** iOS does not let other apps read the People section of Photos. Vision can detect a face but not whose it is.
4. **Vision's content labels are a fixed list** (beach, snow, Christmas tree, food and so on). It can tell "there is a Christmas tree", not "this is mum's birthday party".
5. **The first scan takes time** on a library with tens of thousands of photos. The app scans gradually, can stop midway, and later scans only new photos.
6. **A Mac is required to build the app.** The pure logic (`LumiCore`) can be written and tested on Windows.

Details for each limit are in [docs/05-photo-library.md](docs/05-photo-library.md).

## Read in this order

1. [docs/01-product.md](docs/01-product.md): what the app does and does not do, MVP scope
2. [docs/02-architecture.md](docs/02-architecture.md): modules, directory tree, data flow
3. [docs/03-data-model.md](docs/03-data-model.md): the data types in `LumiCore`, the SwiftData schema
4. [docs/04-grouping-and-naming.md](docs/04-grouping-and-naming.md): grouping photos into events and naming albums
5. [docs/05-photo-library.md](docs/05-photo-library.md): PhotoKit, Vision, permissions, performance
6. [docs/06-screens.md](docs/06-screens.md): a spec for each screen
7. [docs/07-roadmap.md](docs/07-roadmap.md): milestones M0 to M5 and their completion criteria

The design system is in [`DESIGN.md`](DESIGN.md); the logo and app icon are in [`design/logo/`](design/logo/).

## Language

Everything in this repo is written in English: documents, code, comments, commit messages and pull requests. The app itself ships in English and Vietnamese, and album names are generated in whichever of the two the user picks.

## The first day with a MacBook

1. Install the latest Xcode from the App Store and sign in with your Apple ID under Xcode › Settings › Accounts.
2. Create the project: iOS App, SwiftUI, Storage = SwiftData, name `Lumi`, bundle id `com.<your name>.lumi`, placed at the root of this repo.
3. Follow milestone M0 in [docs/07-roadmap.md](docs/07-roadmap.md).
4. Open Claude Code in this directory. [CLAUDE.md](CLAUDE.md) already holds the conventions an agent needs to follow the architecture.

A free Apple Developer account is enough to run the app on your own iPhone, but the app expires after 7 days and has to be reinstalled. Pay (about 149 AUD a year) when you want long-term use or want to invite friends and family through TestFlight.

## Work that can start on Windows now

The `LumiCore` package uses only Foundation, so it can be written and tested with the [Swift toolchain for Windows](https://www.swift.org/install/windows/): event grouping, trip detection, place lookup, the holiday calendar, album naming. This is the part that decides how smart the app is, and it does not need an iPhone to verify. See M1 in the roadmap.

To see it work on the made-up sample library:

```bash
swift run --package-path Packages/LumiCore lumi-preview fixtures/sample-library.json --language vi
```
