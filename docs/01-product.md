# 01. Product

## In one sentence

Lumi organises your photo library for you: it recognises each trip and special occasion, names it, and creates the album once you say yes.

## Users

For now, one person (the repo owner), living in Australia, speaking Vietnamese and English, with years of photos that have never been organised. After that, a few friends and family testing through TestFlight.

The problem to solve: photos sit in one long line ordered by time. To look back at "the China trip" you have to remember which month it was and scroll to find it. Nobody has the patience to build albums by hand for tens of thousands of photos.

## The kinds of album Lumi creates

| Kind | Example names | Recognised by |
|---|---|---|
| Trip | "China trip, Oct 2026", "Melbourne, Mar 2026" | Photos taken far from home over several consecutive days (GPS + time) |
| Holiday | "Christmas in Australia 2026", "Lunar New Year 2026 in Vietnam" | The holiday calendar, plus content labels where present (Christmas tree, fireworks) |
| Day event | "Beach at Bondi, 14 Feb 2026" | Many photos within a few hours in one place, with a dominant content theme |

Photo content (what Vision sees) is used to recognise the theme and make the album name more specific. Time and place are used to work out which photos belong to the same event. Why both are needed is explained in [04-grouping-and-naming.md](04-grouping-and-naming.md).

## Main flow

1. First launch: Lumi explains what it will and will not do, then asks for library access.
2. Lumi scans the library. There is a progress bar, and leaving midway means the scan resumes next time.
3. Lumi shows a list of proposed albums, each with a name, a date range, a photo count and a few preview photos.
4. For each proposal you can: create the album, rename it, remove photos, merge it with another proposal, or dismiss it.
5. Albums are created in the "Lumi" folder of the Photos app. Open Photos and they are there.
6. On later launches Lumi scans only new photos: it adds them to an existing album if they belong to the same event, or proposes a new album.

## Features by phase

### MVP (M0 to M5)

- Scan the whole library; scan incrementally for new photos.
- Recognise trips, holidays and day events.
- Guess where "home" is (the place with photos on the most days); the user confirms or corrects it.
- Name albums in English or Vietnamese.
- Proposal review screen: create, rename, remove photos, merge, dismiss.
- Create albums in the "Lumi" folder; undo (remove the album just created).
- Ignore screenshots when grouping events.
- Loose photos: photos that fit no proposal are shown, never hidden. Lumi suggests adding them to a nearby album or gathering them by season; the user may also leave them alone.
- Tidy up: Lumi suggests screenshots and near-duplicates (keeping the best shot of each set). The user ticks photos and either gathers them into a "To tidy up" album or lets Lumi delete them after an iOS confirmation.

### After the MVP (under consideration, not scheduled)

- More natural album names using on-device Foundation Models (iPhones that support Apple Intelligence).
- Theme albums across time: "Food", "Pets", "Sunsets".
- More tidy-up kinds: blurry photos, old documents and receipts.
- The user's own rules: "photos taken at this address always go into the Grandma's house album".
- Background scanning while the device is charging.

## Not doing

- No editing, hiding or moving of photos.
- No deleting unless the user ticked the photos on the Tidy up screen and confirmed. Lumi never deletes on its own.
- No touching albums the user made.
- No sending photos or information about photos off the device.
- No identifying who people in photos are.
- No accounts, no server, no ads, no analytics.

## Experience principles

1. **Never lose a photo by surprise.** Album work can be undone by deleting an album, and deleting an album does not delete photos. The one destructive action, deleting ticked photos in Tidy up, is opt-in, confirmed by iOS, and recoverable from Recently Deleted for 30 days.
2. **Automatic, but never presumptuous.** Lumi proposes; it creates an album only after the user approves.
3. **Few and right beats many and messy.** Missing a small event is better than proposing 400 fragmentary albums. Events below the photo-count threshold are not proposed.
4. **An album name should make sense when read aloud.** If there is not enough evidence for a good name, use an honest one built from place and date; do not invent a theme.
5. **Explainable.** Every proposal says why these photos belong together ("5 days, 7,400 km from home").
