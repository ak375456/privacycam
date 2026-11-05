# PrivacyCam — a small privacy story

The revised film opens with a question, establishes on-device editing and
public source code, then demonstrates faces, number plates, QR codes,
children's whole bodies, and PDFs. It ends with “That's PrivacyCam,” with
quiet platform availability. There is no purchase pitch or voiceover.

## Deliverables

- `output/v2/privacycam-reddit-v2-30s.mp4`: complete 30-second story.
- `output/v2/privacycam-reddit-v2-15s.mp4`: quicker edit covering all five demos.
- `output/v2/privacycam-cover-v2.png`: matching cover.
- `output/v2/reddit-post-v2.md`: suggested post copy and store/source links.

1080 × 1350 (4:5), 30 fps, H.264/yuv420p, AAC stereo at 48 kHz, fast-start MP4.
The story is carried by on-screen text when audio is muted. The soundtrack
has a sparse opening followed by a quicker pulse and timed reveal sounds.

## Reproduce and edit

Requires Node.js 20+ and FFmpeg on PATH.

```sh
npm ci
npm run render
```

The source archive includes all the raster assets needed for rendering. It
runs outside the Flutter repository. `render-v2.cjs` owns loading, audio,
rendering, and the short edit. `scenes-v2.cjs` owns scene copy, composition,
mask animation, and timings. Use `npm run stills` to inspect scene frames.

The original cut remains separate in the app workspace. In that workspace,
`npm run render:v1` reproduces it; the v2 source archive contains the latest
film only.

## Why the hook says “before sharing”

The actual camera captures a photo, then returns it for analysis and editing.
The current app does not redact a live camera preview before the shutter.
The hook therefore asks: “What if your photos could keep a secret?” followed
by “Before you share them.”

The media-processing statement is “No media upload for processing.” The
open-source statement is “Peek inside,” with the actual public repository
URL. Source availability permits inspection; it is not presented as proof of
an absolute zero-network claim. The app's own privacy policy distinguishes
media handling from limited third-party SDK diagnostics.

## Demo provenance

- The phone panel is a capture of the real Flutter editor widget with fictional
  media and seeded review state, from the first production pass.
- The group, car, and document originals are existing synthetic project assets.
- Face, whole-body, and QR results are rendered through the real
  `ExportService` with explicit fixture bounds. Those bounds are deliberately
  supplied for the demonstration; this is not a detection benchmark.
- The children are entirely fictional. Their original image was generated
  with the built-in `image_gen` tool. Their full-body masks were then created
  with PrivacyCam's export renderer, rather than generated as pretend results.
- The QR encodes `https://example.com/privacycam-demo`. It is a demonstration
  code without private information; its protected state uses solid blackout.

From the Flutter repository, the derived assets can be refreshed with:

```sh
flutter test --no-pub promo/prepare_demo_assets_test.dart --reporter expanded
```

This asset-preparation harness passes and verifies the actual export service's
metadata-removal result. The image-generation prompt and output provenance
are included in `assets/children-imagegen-prompt-v2.txt` and
`assets/demo-provenance-v2.json`.

## Validation

`python3 validate-v2.py` decodes both complete videos and checks dimensions,
frame counts, duration, pixel format, audio codec/sample rate, clipping headroom,
unwanted black intervals, and fast-start metadata order. The report is
`output/v2/validation.json`. Scene frames are also inspected visually.

## Links

- Source: https://github.com/ak375456/privacycam
- iOS: https://apps.apple.com/pk/app/privacycam-safe-redactor/id6790542130
- Android: https://play.google.com/store/apps/details?id=app.privacycam.photo.redactor

No Reddit post or external message has been sent.
