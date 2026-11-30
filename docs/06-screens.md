# 06. Screens

A spec of content and behaviour. Appearance (colours, type, spacing) will live in `DESIGN.md` and the mockups, done in step 3 of the plan.

UI text below is the English base copy; the Vietnamese translation lives in the String Catalog.

The root is a `TabView` with 3 tabs: **Proposals**, **Albums**, **Settings**.

## 1. Onboarding

Three short pages, then the permission dialog.

1. What Lumi does: "Lumi finds the trips and special occasions in your photos and proposes albums for them."
2. What Lumi does not do: "Lumi never edits a photo and never deletes one on its own. Your photos never leave your device."
3. Why Full Access is needed, with a "Continue" button that opens the iOS dialog.

States:

- Full Access granted: go to the Scan screen.
- Limited or denied: an explanation screen with an "Open Settings" button.

## 2. Scan

Full screen on first run; afterwards a thin strip at the top of the Proposals tab.

- Progress bar, "Looked at 12,400 of 38,210 photos", estimated time left.
- Two phases shown separately: "Reading dates and places" (fast), "Looking at photo content" (slow).
- A "Pause" button and "See proposals now" (appears once phase one is done).
- Small print: "You can leave the app. Lumi will pick up where it left off."

After phase one, if home is not confirmed yet: a card asking "Is your home near Sydney?" with "Yes" and "Choose another place" (a list of the places with the most days of photos).

## 3. Proposals (main tab)

An overview of one year as a loose cluster of photo circles, the "album circle".

- Each proposed album is a circle showing its cover photo. The circle's area follows the photo count, so the biggest album is the biggest circle. The layout is packed organically, not on a grid.
- Loose photos (photos in no proposal) appear as small dots between the circles.
- Gestures: pinch to zoom, drag to pan, tap a circle to zoom to it and select it, tap it again or "Show all" to return. Zoom stops at album level; there is no day-level zoom for now.
- Motion: circles pop in one after another and drift slightly; the background takes a soft glow from the selected album's cover. All of it is off under Reduce Motion.
- Selecting a circle shows the album name, the explanation (`reason`), the primary button "Create album", "Not an album" (dismiss) and "See photos" (opens Proposal detail).
- With nothing selected, the panel shows the album count and two rows: "27 loose photos" (opens Loose photos) and "14 photos to tidy up" (opens Tidy up).
- A year switcher at the top.
- Accessibility: every circle is a button with the album name and photo count; zoom in and zoom out buttons mirror the pinch gesture.

Weak proposals are the smallest circles; when there are many, they are collected behind "Show 41 smaller proposals".

Empty states:

- Scan not finished: the progress strip.
- Scan finished, no proposals left: "Your library is tidy. Lumi will propose albums when there are new photos."

## 4. Proposal detail

- Album name, tap to edit.
- A grid of every photo, sectioned by day. Tap a photo to view it large.
- Selection mode: remove the selected photos from the proposal.
- "Merge with..." opens a list of proposals close in time.
- "Split by day" for long trips (after the MVP if it proves complex).
- A fixed button at the bottom: "Create album (312 photos)".

After creating: a short message "Created in the Lumi folder" with an "Undo" button for a few seconds.

## 4a. Loose photos

Photos that fit no proposal. Nothing here is hidden or deleted.

- The count, and the line "They stay in your library exactly as they are."
- "Could join an album": loose photos close in time and place to a proposal or album, each with an "Add" button.
- "Odds and ends": the rest, as a grid.
- Actions: "Gather by season" (creates albums such as "Loose photos, Spring 2026" in the Lumi folder, after approval like any other album) and "Leave them".

## 4b. Tidy up

Suggestions only. Lumi ticks its suggestions by default; the user can untick any of them.

- Sections: "Screenshots and documents" and "Near-duplicates". In each near-duplicate set the best shot is marked "Best shot, kept" and is not ticked.
- Primary button: "Gather 13 into 'To tidy up'" (an album in the Lumi folder; non-destructive).
- Secondary, destructive button: "Delete these 13 instead", with the note "iPhone asks you to confirm. Deleted photos stay in Recently Deleted for 30 days." See "Tidy up" in [05-photo-library.md](05-photo-library.md).

## 5. Albums (tab)

The albums Lumi has created, newest first.

- Each row: cover photo, name, photo count, creation date.
- Tap: view the album's photos, rename, "Open in Photos" (to verify whether an app can open straight to an album; if not, just open the Photos app).
- Swipe: "Remove album", with a confirmation that says "Your photos stay in your library".
- If the last scan added photos to the album: a "+12 new photos" badge.

## 6. Settings

- Home: the current place, a button to change it.
- Album name language: English / Tiếng Việt.
- Detail level: from "Fewer, larger albums" to "More, smaller albums" (a three-step slider that changes the thresholds in `GroupingConfig`).
- Holidays: toggle each occasion.
- Rescan everything.
- View dismissed proposals, with restore.
- About: version, privacy commitment, GeoNames data credit.

## Shared components (built in M2)

`AlbumCircle`, `CircleCluster`, `PhotoStrip`, `PhotoGrid`, `ScanProgressBar`, `ReasonLabel`, `EmptyState`, `PrimaryButton`, `ConfirmSheet`. Each has a Preview with fake data.
