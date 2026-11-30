# Lumi logo and app icon

The mark is the album circle in miniature: one large amber circle (the biggest album) with smaller circles around it. Chosen by the repo owner on 2026-11-30 (option A, "Cluster"). Colours come from `DESIGN.md`.

| File | Use |
|---|---|
| `app-icon-dark.svg`, `app-icon-dark.png` | App icon, default and dark appearance. Square and full-bleed at 1024 px; iOS applies the corner mask. |
| `app-icon-light.svg`, `app-icon-light.png` | App icon for the light appearance, if one is offered. |
| `mark-on-dark.svg`, `mark-on-light.svg` | The mark alone on a transparent background, for the onboarding screen, the README or a web page. |

The SVG files are the source. The PNG files are rendered from them at 1024 by 1024.

Rules:

- Do not add a wordmark inside the app icon. Next to the mark, the wordmark is "Lumi" in the system font, Semibold.
- Keep clear space around the mark of at least the radius of the smallest circle.
- Do not recolour the large circle; it is always the `amber` token.

To verify in milestone M0: how Xcode's icon tooling wants the dark and tinted variants supplied for iOS 26.
