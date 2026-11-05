# PrivacyCam — Reddit promo

Two completed product-film cuts, designed for Reddit's feed:

- `output/privacycam-reddit-25s.mp4`: photos, video, PDF, on-device processing,
  and store availability.
- `output/privacycam-reddit-10s.mp4`: a quick before/after, the actual editor,
  and store availability.
- `output/privacycam-cover.png`: a matching cover frame.

Both cuts are 1080 × 1350 (4:5), 30 fps, H.264/yuv420p, with stereo AAC audio
and fast-start playback. On-screen text carries the story with audio muted.
The soundtrack and confirmation sounds are synthesized by the renderer.

## Edit and render

Requires Node.js 20+ and FFmpeg available on PATH.

```sh
cd promo
npm ci
npm run render
```

The standalone source archive opens directly at this folder; run `npm ci`
and `npm run render` there. All media needed for rendering is included under
`assets/`. The raw working video frames are regenerated automatically.

Edit scene copy, composition, colors, and timing in `render.cjs`. Scene timing
is collected in `scenes`; the final `encode` calls define the two cuts.
`node render.cjs --stills` renders inspection frames without encoding videos.

The repository's original assets are a fallback. The packaged project uses the
copies inside `assets/`, so it also renders outside the Flutter repository.

## App-screen provenance

The phone panels contain raster captures of the actual `ReviewScreen`,
`EditorScreen`, `PdfReviewScreen`, and `PdfEditorScreen` Flutter widgets, with
seeded fictional media and redaction state. They are not recordings of a user
session, nor are they fabricated replacement interfaces. Their capture harness
uses Roboto and the real Material icon font to avoid the test engine's default
placeholder fonts. The phone frame and surrounding motion are promotional
composition.

To refresh these captures from the app repository on this Mac:

```sh
flutter test --no-pub promo/capture_screens_test.dart --reporter expanded
```

The full film's video scene reuses the bundled, stacked before/after demo at a
compact size. Its source resolution is 480 × 540. It has not been represented
as newly captured HD footage. The photo and PDF results are existing synthetic
demonstration assets; they do not establish detection accuracy.

The source widgets show review/edit states. Enlarged protected assets show the
intended result separately. Automatic results still require user review, as
the video states.

## Store destinations

- App Store: https://apps.apple.com/pk/app/privacycam-safe-redactor/id6790542130
- Google Play: https://play.google.com/store/apps/details?id=app.privacycam.photo.redactor

Both public listings were checked on October 20, 2026. The ending names the
stores; video pixels themselves are not clickable. Put the links in the post
body or a comment as appropriate for the community.

## Asset credits and reuse

- PrivacyCam icon and original app UI: project brand assets. See the project's
  `TRADEMARKS.md` and source license. This production is for the brand owner.
- Synthetic photo/PDF pairs: existing PrivacyCam demonstration assets. See
  `ASSET_PROVENANCE.md` in the repository and the included `CREDITS.md`.
- Embedded car video: derivative of “Car, Automobile, Vehicle” by MabelAmber,
  Pixabay, source https://pixabay.com/videos/car-automobile-vehicle-28132/.
  Subject to the Pixabay Content License; the repository's provenance and
  bundled license notice are included. Do not redistribute it as standalone
  stock footage.
- DM Sans: Google Fonts, SIL Open Font License. The font and its complete
  license are included in `assets/`.
- Audio: original programmatic synthesis in `render.cjs`; no stock music or
  external audio recording is used.

## Validation

The source-widget capture harness passes. The delivered videos are checked for
codec, dimensions, duration, complete decoding, black frames, and audio peaks.
Frames from each scene and transition are inspected for text and framing.

Nothing has been published to Reddit. `reddit-post.md` contains suggested
copy and the store links for the owner to use.
