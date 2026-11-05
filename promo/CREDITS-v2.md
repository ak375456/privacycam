# PrivacyCam story film — v2 asset notes

## Existing project assets

PrivacyCam's app icon and source UI are the owner's brand assets. The group
photo, car photo, and document pairs are existing synthetic demonstration
media. See the included `ASSET_PROVENANCE.md`, `TRADEMARKS.md`, and source
`LICENSE` for their respective project notices.

The real editor screenshot uses fictional seeded media and review state.

## New fictional children image

Created using the built-in `image_gen` tool on October 20, 2026.

- Project original: `assets/children-original-v2.png` (1536 × 1024).
- Protected derivative: `assets/children-protected-v2.png`.
- Exact generation prompt, mode, and original tool-output path:
  `assets/children-imagegen-prompt-v2.txt`.

The two children are fictional. The photograph was generated without any
reference person. The protected derivative uses PrivacyCam's actual pixelation
renderer on full-person rectangles, with the fixture bounds documented in
`assets/demo-provenance-v2.json`.

## New QR and face derivatives

The QR is generated with the existing Dart `qr` package for an example.com
demo URL, then blacked out with PrivacyCam's own renderer. The face example
uses the same real renderer on the existing synthetic group photo. See
`prepare_demo_assets_test.dart` for reproduction inside the app repository.

## Type and audio

DM Sans from the official Google Fonts repository, under the included SIL
Open Font License (`assets/DM_SANS_OFL.txt`).

All audio is original programmatic synthesis in `render-v2.cjs`. No voice,
stock music, or stock video is used in this revision.
