# 04. Grouping events and naming albums

This whole document describes `LumiCore`: pure logic, Foundation only, written and tested on Windows.

## Why not rely on photo content alone

The original request was to group "mainly by content", with the examples "the China trip" and "Christmas in Australia 2026". Those two examples show that the thing to recognise is an **event**, and an event is defined by three signals:

| Signal | Source | Question it answers |
|---|---|---|
| Time | Capture date | Which photos were taken in the same stretch? Does it coincide with a holiday? |
| Place | The photo's GPS | Where? Is it far from home? |
| Content | Vision labels | What is in the photo? What is the theme of this stretch? |

Looking at content alone, a stone wall in China and one in Spain get the same label, "stone wall". "Christmas", on the other hand, can be recognised from both the calendar (25 December) and content (a Christmas tree). So Lumi uses time and place to **bound** an event, and content to **understand and name** it.

## The steps

```
[PhotoRecord] → filter → find home → cut trips → cut day events
             → tag holidays → find themes → score → name → [AlbumDraft]
```

Every number below lives in `GroupingConfig`. They are sensible starting points, not yet verified against a real library; M2 includes tuning them after a run on the repo owner's photos.

### 1. Filter

- Screenshots: excluded from event grouping.
- Photos with no capture date: skipped.
- Videos: treated like photos.

### 2. Find home (`HomeDetector`)

Divide the map into cells of about 5 km. The cell with photos on the **most distinct days** is home. Counting days rather than photos keeps a trip with 2,000 photos from being mistaken for home.

Someone who has moved house has several "homes" over different periods. The MVP supports one home, which the user confirms or corrects during onboarding. Multiple homes by period is later work, noted here so it is not forgotten.

### 3. Cut trips (`TripSegmenter`)

Walk the photos in time order. A trip is a run of consecutive photos that:

- are more than `tripMinDistanceKm` from home (default 100 km),
- span at least `tripMinDays` (default 2 days with photos),
- end when a photo is taken inside the home area, or when there are no photos for `tripMaxGapDays` (default 4 days).

Photos without coordinates that fall inside a trip's time span are absorbed into that trip. This is how photos friends sent through a messaging app during the trip still land in the right album.

Going far for a single day (say driving 150 km and back) does not meet `tripMinDays`, so it is handled as a day event in step 4.

### 4. Cut day events (`DayEventSegmenter`)

For the remaining photos (not part of any trip), cut a new cluster at a quiet gap longer than `eventGapHours` (default 3 hours) or a jump farther than `eventJumpKm` (default 5 km). Keep only clusters with at least `eventMinPhotos` (default 15).

The photo-count threshold is what keeps the proposal list from fragmenting. Three photos of lunch do not make an album.

### 5. Tag holidays (`HolidayCalendar`)

| Occasion | Date range | Notes |
|---|---|---|
| Christmas | 24 to 26 December | |
| New Year | 31 December to 1 January | |
| Lunar New Year (Tết) | From 2 days before to the 5th day | The first day comes from a fixed table for 2000 to 2050 (`LunarNewYearTable`), not from lunar-calendar maths at run time. The table follows Vietnam, which differs from China by one day in 2007 and 2030 |
| Halloween | 31 October | Tagged only when content labels support it |
| Birthday | No calendar | Recognised by content only (cake, candles) |

Rules:

- A day event that falls inside a holiday range becomes kind `holiday`. Clusters belonging to the same holiday (the evening of the 24th and the morning of the 25th) are merged into one.
- A trip that covers a holiday stays a trip; the holiday appears in the name only when most of the trip falls inside it. "Japan trip, 20 Dec to 5 Jan" is not renamed "Christmas in Japan".
- For a holiday at home the photo threshold drops to `holidayMinPhotos` (default 8), because people want a Christmas album even if they took few photos.
- Matching content labels (Christmas tree, fireworks) raise `confidence` but are not required. The calendar is enough.

Implementation notes (`EventBuilder`):

- A cluster belongs to a holiday when it has at least `holidayClusterMinPhotos` photos (default 3) and more than half of them fall on that holiday's local days. The minimum keeps a stray everyday photo taken during a week-long holiday out of the album. The clusters of one holiday are merged first and the photo threshold is applied to the merged event.
- A trip carries a holiday only when more than `tripHolidayMinShare` of its photos (default 50%) were taken during it.
- A photo is named after the largest city within `placeRadiusKm` (default 30 km), falling back to the nearest city within 100 km.

Known limit: a single photo located at home in the middle of a trip (for example one received from someone at home that carries its own GPS) closes the trip and starts a new one. Whether this matters in practice is to be checked on a real library in M2.

The holiday table is data, not code: adding an occasion (Mid-Autumn Festival, Easter, Australian public holidays) needs no change to the algorithm.

### 6. Find themes (`ThemeResolver`)

Vision returns fine-grained labels in English. `LabelTaxonomy` groups them into a small number of themes with display names:

| Theme | Example Vision labels grouped into it |
|---|---|
| Beach | beach, shore, ocean, surfboard |
| Snow | snow, ski, snowman |
| Food | food, dessert, restaurant |
| Birthday party | birthday_cake, candle, balloon |
| Wedding | wedding, bride, bouquet |
| Hiking and camping | mountain, trail, tent, forest |
| Pets | dog, cat |
| Concert | concert, stage |

The labels in the right-hand column are illustrative. Vision's real label list has to be read from a real device in M4 before the official mapping is written.

A theme is attached to an event when at least `themeMinShare` of its photos (default 30%) carry a label in that theme with confidence above `labelMinConfidence` (default 0.6). If no theme qualifies, the event has no theme and the album name uses place and date.

### 7. Score

`confidence` combines: photo count, number of days, distance from home, whether it coincides with a holiday, whether there is a clear theme, and the share of favourites. It orders the proposal list (big trips first) and hides weak proposals behind a "Show more" button.

### 8. Name (`AlbumNamer`)

Place names come from `Gazetteer`: the GeoNames city table bundled in the package (name, country, state, coordinates, population). It finds the city nearest to a coordinate within an allowed radius.

How specific the place name is depends on distance:

| Situation | Name used | Example |
|---|---|---|
| In a country other than home, several cities | Country | "China" |
| In a country other than home, one city | City | "Tokyo" |
| Same country, far from home | City | "Melbourne" |
| Near home | Nearest suburb or small town | "Bondi" |
| Holiday | Country | "Australia" |

Name templates, chosen in priority order:

| Kind | English | Vietnamese |
|---|---|---|
| Holiday | "Christmas in Australia 2026" | "Giáng sinh ở Úc 2026" |
| Lunar New Year | "Lunar New Year 2026 in Vietnam" | "Tết 2026 ở Việt Nam" |
| Trip within one month | "China trip, Oct 2026" | "Chuyến đi Trung Quốc 10/2026" |
| Trip spanning two months | "Japan trip, Dec 2026 to Jan 2027" | "Chuyến đi Nhật Bản 12/2026 đến 01/2027" |
| Event with a theme | "Beach at Bondi, 14 Feb 2026" | "Bãi biển ở Bondi, 14/02/2026" |
| Event without a theme | "Bondi, 14 Feb 2026" | "Bondi, 14/02/2026" |
| No place | "14 Feb 2026" | "Ngày 14/02/2026" |

Vietnamese country names come from `Locale(identifier: "vi").localizedString(forRegionCode:)`. To verify: that this returns correct results in Swift on Windows; if not, bundle a table of country names.

When two albums would share a name (two Melbourne trips in the same month), the later one gets its start date added.

Alongside the name comes `reason`, the explanation shown to the user: "312 photos over 9 days, 8,900 km from home" or "41 photos on 24 and 25 December".

## Stability across scans

Re-running the algorithm after new photos arrive must not produce duplicate albums or lose the user's edits. Each event has a `stableKey`:

- Trip: `trip:<local start date>:<country code or main city id>`
- Holiday: `holiday:<occasion code>:<year>:<country code>`
- Day event: `day:<date>:<map cell>`

`ProposalEngine` (in the app) reconciles new `AlbumDraft` values with stored `AlbumProposal` rows:

| Situation | Handling |
|---|---|
| `stableKey` not seen before | Create a new proposal |
| Exists, status `proposed` | Update the photo list and suggested name; keep `customTitle` |
| Exists, status `created` | New photos in the event are added to the album (except photos the user removed) |
| Exists, status `dismissed` | Do nothing |
| Key differs but the time spans overlap by more than 50% | Treat as the same event; happens when new photos shift a trip's start date |

## Trying it out

`lumi-preview` prints the albums proposed for a JSON file of photo records:

```bash
swift run --package-path Packages/LumiCore lumi-preview fixtures/sample-library.json --language vi
```

`fixtures/sample-library.json` is a made-up library of one person's year in Sydney, written by `tools/make_sample_library.py`. `fixtures/sample-library.expected.json` holds the albums it must produce, and a test compares the two.

## Fixtures and tests

`fixtures/` holds fake libraries as JSON (`[PhotoRecord]`) with expected results. No real photos are needed: the algorithm only looks at dates, coordinates and labels.

Required cases:

1. A year in Sydney with 9 days in China across three cities in the middle. Expected: one "China trip" album.
2. The evening of 24 and morning of 25 December at home, 30 photos, half labelled Christmas tree. Expected: one "Christmas in Australia 2026" album.
3. A trip with 40 photos lacking coordinates mixed in. Expected: those 40 photos are in the trip album.
4. Two Melbourne trips in one month. Expected: two albums with different names.
5. A Japan trip from 20 December to 5 January. Expected: one trip album, no separate Christmas or New Year album.
6. An ordinary day with 6 scattered photos. Expected: no proposal.
7. A photo taken at 23:50 Beijing time on the last day of a trip. Expected: it belongs to the correct local day.
8. Add 20 new photos to case 1 and run again. Expected: `stableKey` is unchanged.
9. A library where no photo has coordinates. Expected: no crash; only time-based events and holidays.
10. An empty library, and a library with one photo.

Performance requirement: 50,000 `PhotoRecord` values processed within a few seconds on an ordinary computer. The algorithm is one sort followed by linear passes; only `Gazetteer` needs a grid index so it does not compare against every city.
