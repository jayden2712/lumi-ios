# 06. Screens

A spec of content and behaviour. Appearance (colours, type, spacing) will live in `DESIGN.md` and the mockups, done in step 3 of the plan.

UI text below is the English base copy; the Vietnamese translation lives in the String Catalog.

The root is a `TabView` with 3 tabs: **Proposals**, **Albums**, **Settings**.

## 1. Onboarding

Three short pages, then the permission dialog.

1. What Lumi does: "Lumi finds the trips and special occasions in your photos and proposes albums for them."
2. What Lumi does not do: "Lumi never deletes or edits a photo. Your photos never leave your device."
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

A list of cards ordered by `confidence`, grouped by year.

Each card:

- Album name.
- Subtitle: date range, photo count.
- A strip of 4 to 5 preview photos (favourites first, spread evenly over time).
- The explanation (`reason`).
- Primary button "Create album"; secondary button "Dismiss".

At the top: a kind filter (All, Trips, Holidays, Events) and a "Create all" button with confirmation ("Create 23 albums in the Lumi folder?").

Weak proposals are collected under "Show 41 smaller proposals".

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

`ProposalCard`, `PhotoStrip`, `PhotoGrid`, `ScanProgressBar`, `ReasonLabel`, `EmptyState`, `PrimaryButton`, `ConfirmSheet`. Each has a Preview with fake data.
