---
version: 1
name: Lumi
description: Lumi sorts a photo library into albums. Its interface is built around one idea, the album circle, a loose cluster of photo circles where the biggest album is the biggest circle. The photos carry the colour; the interface stays near-black (or near-white), with a single amber reserved for selection and the main action. Dark is the primary theme.

colors:
  # Dark theme (primary)
  ground: "#0F1011"
  surface: "#1B1C1E"
  text: "#F3F3EF"
  grey: "#A6A9AD"
  faint: "#6E7276"
  hairline: "#2A2C2F"
  muted-fill: "#3A3D41"
  amber: "#F5B02E"
  amber-text: "#F5B02F"
  on-amber: "#17181B"
  danger-text: "#FF6B5E"
  bar: "rgba(30,31,33,0.94)"
  # Light theme
  light-ground: "#FBFBFA"
  light-surface: "#FFFFFF"
  light-text: "#17181A"
  light-grey: "#5F6368"
  light-faint: "#A3A6AA"
  light-hairline: "#E7E7E3"
  light-muted-fill: "#D5D5D0"
  light-amber: "#F2A516"
  light-amber-text: "#A14F00"
  light-danger-text: "#B3261E"
  light-bar: "rgba(255,255,255,0.94)"
  # On photos, both themes
  on-photo: "#FFFFFF"
  photo-scrim: "rgba(0,0,0,0.7)"

typography:
  hero-number: { fontFamily: SF Pro Display, fontSize: 68, fontWeight: 300, lineHeight: 72, letterSpacing: -0.035em }
  statement:   { fontFamily: SF Pro Display, fontSize: 28, fontWeight: 300, lineHeight: 36, letterSpacing: -0.02em }
  title:       { fontFamily: SF Pro Display, fontSize: 30, fontWeight: 600, lineHeight: 36, letterSpacing: -0.02em }
  panel-title: { fontFamily: SF Pro Display, fontSize: 22, fontWeight: 600, lineHeight: 28, letterSpacing: -0.01em }
  lead:        { fontFamily: SF Pro Display, fontSize: 20, fontWeight: 300, lineHeight: 27, letterSpacing: -0.01em }
  button:      { fontFamily: SF Pro Text, fontSize: 16, fontWeight: 600 }
  row-title:   { fontFamily: SF Pro Text, fontSize: 16, fontWeight: 500 }
  body:        { fontFamily: SF Pro Text, fontSize: 15, fontWeight: 400, lineHeight: 22 }
  caption:     { fontFamily: SF Pro Text, fontSize: 13, fontWeight: 400, lineHeight: 18 }
  section:     { fontFamily: SF Pro Text, fontSize: 13, fontWeight: 600 }
  circle-label: { fontFamily: SF Pro Text, fontSize: 11, fontWeight: 600 }
  tab-label:   { fontFamily: SF Pro Text, fontSize: 10, fontWeight: 500 }

spacing:
  screen-margin: 20
  row-height: 44
  tall-row-height: 56
  grid-gap: 2
  circle-gap: 5
  section-gap: 22

radii:
  circle: 50%
  primary-button: 26
  thumbnail: 10
  tab-bar: 30

motion:
  ease-standard: cubic-bezier(0.4, 0, 0.2, 1)
  ease-arrive: cubic-bezier(0.2, 0.8, 0.2, 1)
  ease-zoom: cubic-bezier(0.3, 0.9, 0.3, 1)
  pop: 700ms
  zoom: 800ms
  glow: 900ms
  rise: 500ms
  stagger: 70ms
---

# Lumi design

This file is the source of truth for how Lumi looks and moves. The mockups show it applied; the SwiftUI `DesignSystem/` module (milestone M2) implements it. Values in the front matter are the tokens: views use tokens, never raw hex values or numbers.

The mockups use Inter as a stand-in. The app uses the system font (SF Pro), so it follows Dynamic Type and the user's language.

## Overview

Lumi means light. A photo library is already full of colour, so the interface gets out of its way: a near-black ground, quiet text, and the photos themselves as the only imagery. One amber, the colour of a lamp, marks what is selected and what the main action is. Nothing else is amber.

The signature is the **album circle**: every proposed album is a circle filled with its cover photo, and the circle's area follows its photo count. The circles sit in a loose, hand-packed cluster, not a grid. Loose photos, the ones that belong to no album, are small dots in the gaps. The whole cluster can be pinched, dragged and tapped. A person should understand their year at a glance before reading a single word.

Three rules follow from this:

1. **Photos are the palette.** No illustrations, no icons standing in for photos, no coloured blocks. If there is no photo yet, show a neutral `muted-fill`.
2. **One hero per screen.** The album circle on Proposals, a big number on Scan, Loose photos and Tidy up, a full-bleed photo on Onboarding and Proposal detail.
3. **Circles mean albums.** Circular photo crops are reserved for albums and loose photos. Individual photos inside a list or grid stay square or keep their own shape.

## Colors

### Ground and text

| Token | Dark | Light | Use |
|---|---|---|---|
| `ground` | `#0F1011` | `#FBFBFA` | Screen background |
| `surface` | `#1B1C1E` | `#FFFFFF` | Raised areas, rarely needed |
| `text` | `#F3F3EF` | `#17181A` | Primary text |
| `grey` | `#A6A9AD` | `#5F6368` | Secondary text. Passes 4.5:1 on `ground` in both themes |
| `faint` | `#6E7276` | `#A3A6AA` | Chevrons and inactive dots only, never text |
| `hairline` | `#2A2C2F` | `#E7E7E3` | 1 pt separators and outlines |
| `muted-fill` | `#3A3D41` | `#D5D5D0` | Off switches, unselected bars, photo placeholders |

### Amber

| Token | Dark | Light | Use |
|---|---|---|---|
| `amber` | `#F5B02E` | `#F2A516` | Fill of the primary button, selection ring, progress, on switches |
| `amber-text` | `#F5B02F` | `#A14F00` | Text actions and links. The light value is darker because amber text fails contrast on white |
| `on-amber` | `#17181B` | `#17181B` | Text on an amber fill |

### Danger

`danger-text` (`#FF6B5E` dark, `#B3261E` light) appears in exactly one place: the opt-in "Delete these instead" action on Tidy up. It is text only, never a filled button, so the non-destructive action stays the visual default.

### On photos

Text over a photo is always `on-photo` white, sitting on a `photo-scrim` gradient that runs from transparent to 70% black. This is the same in both themes.

### The glow

On the Proposals screen the background takes a soft glow from the selected album's cover: the cover image, blurred heavily (about 60 pt), at 30% opacity, fading out towards the bottom. With nothing selected, the largest album glows at 14%. The glow is atmosphere, not information, and text never sits on it except the screen title.

### Rules

- Amber is for selection and the primary action. Do not use it for decoration, headings or icons.
- At most one amber fill per screen.
- Dark is the primary theme and the one to design first. Light must be checked, not assumed.

## Typography

System font throughout. Two weights do most of the work: Light (300) for large numbers and statements, Semibold (600) for titles and emphasis inside a sentence.

- `hero-number` is for the one number a screen is about: "264 of 828", "27 loose photos".
- `statement` and `lead` are sentences in Light with the key words in Semibold: "**8 albums** found in 828 photos."
- `title` is the screen title, left-aligned, at the top.
- `caption` in `grey` explains; it never carries the only copy of an important fact.
- Numbers that change in place use tabular figures.
- Labels inside circles (`circle-label`) are counter-scaled while zooming so they stay readable instead of growing with the photo.

Every text style maps to a Dynamic Type text style in `DesignSystem/`; sizes here are the default-size values.

## Layout

- Screen margin 20 pt. Photo grids break the margin and run edge to edge with 2 pt gaps.
- Flat rows separated by hairlines, 44 pt tall, or 56 pt when they carry a second line. No cards, no boxes around groups.
- Section headers are `section` text with a hairline under them and an optional count on the right.
- The primary action sits at the bottom of the screen, full width. A screen has one.
- The tab bar floats: a rounded bar inset 20 pt from the sides, with three tabs (Proposals, Albums, Settings).
- Touch targets are at least 44 by 44 pt, including text buttons.

### The album circle

- Circle area is proportional to photo count; radius is `k * sqrt(count)`, with `k` chosen so the cluster fills about 60% of its bounding circle.
- Circles are packed towards the centre with a 5 pt gap, the largest slightly off-centre so the cluster looks grown, not arranged. The layout is computed in `LumiCore` (`CircleLayout`) so it is deterministic and testable.
- Loose photos are dots of 14 to 22 pt placed in the free gaps.
- Circles above about 40 pt radius show the album name and count; smaller ones show the count only.
- There is no outline around the cluster and no clipping circle. The cluster fades at the top and bottom edges of its area.
- Zoom range 0.7x to 5x. Zoom stops at album level.

## Elevation and depth

Depth comes from the photos and the glow, not from stacked surfaces. Shadows appear in two places only: under album circles (soft, 6 pt offset, 18 pt blur, 35% black) so they read as objects floating over the ground, and under the floating tab bar. Bars that sit over scrolling content use the system material.

## Shapes

- Circles: albums and loose photos.
- Pills: the primary button (52 pt tall, fully rounded), the tab bar, and small overlay buttons on photos.
- Rounded rectangles at 10 pt: photo thumbnails in lists and the Tidy up grid.
- Square corners: edge-to-edge photo grids.

## Components

| Component | Description |
|---|---|
| `AlbumCircle` | Circular cover photo, scrim, name and count, 2 pt amber ring when selected. A button. |
| `CircleCluster` | Lays out `AlbumCircle`s and loose dots; owns pinch, drag, tap-to-zoom and "Show all". |
| `PrimaryButton` | Amber pill, `on-amber` text, full width, one per screen. |
| `TextAction` | `amber-text`, 44 pt tall, for secondary actions ("Not an album", "Add", "Leave them"). |
| `DangerAction` | `danger-text` text button. Tidy up delete only. |
| `HeroNumber` | `hero-number` with a `grey` Light unit beside it. |
| `Row` | Flat row with hairline, optional second line, optional chevron or trailing action. |
| `SectionHeader` | `section` text, hairline, optional count. |
| `PhotoGrid` | Edge-to-edge square grid, 2 pt gaps, sectioned by day. |
| `TickBadge` | 22 pt circle on a thumbnail: amber with a dark tick when chosen, white outline when not. |
| `ScanProgressBar` | 4 pt full-width bar, `amber` on `hairline`. |
| `FloatingTabBar` | Rounded bar with three tabs; the active tab is `text` Semibold, the others `grey`. |
| `EmptyState` | One `statement` sentence and, if useful, one `TextAction`. |

Each component ships with a SwiftUI Preview using fake data, in both themes.

## Motion

Personality: calm and premium. Things arrive softly, settle, and then barely breathe. Motion explains what happened (this circle grew because you chose it) and never delays the user.

| Moment | What moves | Duration and easing |
|---|---|---|
| Cluster appears | Each circle scales from 0.3 with a 5% overshoot and fades in, largest first; loose dots follow | `pop` 700 ms, `ease-arrive`, `stagger` 70 ms (40 ms for dots) |
| Idle | Each circle drifts 3 to 6 pt on its own slow loop | 7, 9 and 11 s loops, ease-in-out, alternating |
| Tap a circle | The cluster zooms and pans so the circle is centred; its ring turns amber | `zoom` 800 ms, `ease-zoom` |
| Pinch and drag | The cluster follows the fingers directly | No animation while touching; on release, a short spring back inside the bounds |
| Selection changes | Background glow cross-fades to the new cover | `glow` 900 ms |
| Panel content swaps | New content rises 10 pt and fades in | `rise` 500 ms, `ease-arrive` |
| Album created | The circle lifts, shrinks and travels to the Albums tab (to design in M3) | About 600 ms |

Rules:

- With Reduce Motion on, the pop, drift, travel and glow cross-fade are replaced by plain fades or nothing. Zooming on tap becomes a cross-fade to the zoomed state.
- Drift pauses while the user is touching the cluster and while the app is in Low Power Mode.
- Nothing loops except drift. No bouncing buttons, no shimmer.
- In SwiftUI, prefer springs (`.spring(response:dampingFraction:)`) tuned to match the durations above over fixed curves; gestures must be interruptible.
- The web-only tools in `.claude/skills/` (GSAP, three.js) may be used for HTML prototypes of these motions, never in the app.

## Do's and Don'ts

### Do

- Let the photo be the content: full-bleed covers, edge-to-edge grids, real photos in every preview.
- Explain every proposal in plain words ("46 photos in one evening").
- Keep the non-destructive action as the visual default wherever a destructive one exists.
- Write counts as numerals and keep copy short enough to fit on one or two lines.
- Check every screen in dark, in light, at the largest Dynamic Type size, and with VoiceOver.

### Don't

- No cards, pills used as labels, coloured tags or tinted panels.
- No gradients except the photo scrim and the glow.
- No emoji, no decorative icons, no illustrations.
- No second accent colour. If something needs attention, it is either amber or it is text.
- No circular crops for anything that is not an album or a loose photo.
- Never show a face recognised or named; Lumi does not identify people.

## Agent prompt guide

When generating a Lumi screen or component:

1. Start from the dark theme tokens above; derive light by swapping tokens, never by inventing values.
2. Pick the screen's single hero first (album circle, hero number or full-bleed photo), then add flat rows and one primary button.
3. Use real photos from the fixture set for previews. Never draw grey boxes or coloured circles as stand-ins in a finished mockup.
4. Amber appears at most once as a fill. Count it.
5. Describe motion with the tokens in the Motion table and state the Reduce Motion behaviour.
6. All copy in English as the base, sentence case, no exclamation marks.
