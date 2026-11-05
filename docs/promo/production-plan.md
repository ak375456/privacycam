# PrivacyCam promo — creative and production plan

Status: Revision 2 is the current direction: a 30-second story and 15-second
edit in `promo/output/v2/`, covering on-device processing, open source, faces,
plates, QR codes, children's whole bodies, and PDFs. See `revision-v2.md` for
the new script. The earlier 25/10-second files remain in `promo/output/`.
Reddit is the first placement, with live iOS and Android listings supplied by
the user. Screen renders and example media use fictional state; no device
session was recorded. The children image was newly generated, then protected
with the app's actual export renderer.

## Product story

**Share the moment. Keep the details private.**

PrivacyCam helps people find, review, and cover private information in photos,
short videos, and PDFs before sharing a separate exported copy. The promo should
make that benefit visible in its opening seconds, then show the breadth of the
app and its on-device processing.

## Verified in the code

- Photos: face and person detection, sensitive-text classification, possible
  number plates, QR codes, and barcodes. Users choose what to hide and can edit
  the result with selection, rectangle, brush, and eraser tools.
- Redaction styles: blur, pixelate, blackout, emoji, and flowers. Emoji access is
  part of Pro.
- Videos: sampled on-device analysis builds editable redaction tracks. The
  editor supports trimming, removing segments, and muting audio. The current
  limits are 15 seconds free and 60 seconds with Pro.
- PDFs: page-by-page detection and review, custom terms, manual edits, and
  flattened image-page export checked for remaining selectable text. The free
  limit is two pages.
- Export: original media is preserved. Photo and video export paths remove
  source metadata and verify their respective supported metadata checks.
- Pro: a one-time lifetime purchase; longer videos, longer PDFs, emoji masks,
  and batches of up to ten photos.
- Brand: forest `#146B55`, ink `#12201D`, mint `#E4F3EC`, and warm canvas
  `#F7F8F5`, with rounded components and strong, simple headings.

These findings come from source inspection, not a new end-to-end device test.
Core references: `lib/core/theme.dart`, `lib/domain/models.dart`,
`lib/services/detection_service.dart`, `lib/services/video_analysis_service.dart`,
`lib/services/export_service.dart`, `lib/services/pdf_service.dart`,
`lib/presentation/screens/pro_screen.dart`, and the photo/video/PDF screens.

## Creative direction

Make an editorial product film with generous space and deliberate movement.
Use forest-green backgrounds for the opening and ending, warm ivory for the
demonstrations, and mint for subtle selection and confirmation accents.

Large, short headlines carry the story. Close crops make a face, plate, or
private text readable on a phone. A narrow scanning line introduces detection;
a decisive wipe or mask reveal demonstrates the result. Smooth camera moves,
restrained depth, and matched transitions connect the scenes. Real rendered
app screens establish the product's identity.

The edit should still make sense with audio muted. Default to English on-screen
copy, without voiceover. Use a restrained electronic pulse and original subtle
sound effects for scans, selections, and the closing reveal.

## Initial 25-second storyboard

| Time | On-screen copy | Picture and movement |
| --- | --- | --- |
| 0–3 s | **Some details aren't for everyone.** | Open on a photo filling the frame. Move toward one clearly visible private detail; a fine green outline finds it. Show the product benefit before a full logo introduction. |
| 3–8 s | **Keep the moment. Hide the details.** | A satisfying before/after reveal covers the detail. Cut to the actual photo review/editor, with faces and a number plate as the clearest examples. One visible selection demonstrates user control. |
| 8–13 s | **Privacy that moves with you.** | A short real video excerpt shows a redaction following a moving subject or plate. Briefly reveal the actual timeline/editor so the feature is tied to the app. |
| 13–18 s | **Keep private text private.** | Move into a sample PDF. Names/contact details or a card number receive solid masks. Briefly show page review and the export result. |
| 18–22 s | **Photos. Videos. PDFs.** / **Processed on your device.** | Bring the three media examples into one clean composition. Resolve to an app screen and the on-device message. Keep copy sequential and easy to read. |
| 22–25 s | **PrivacyCam** / **Share with confidence.** | App icon and name settle into a calm end card. Use the appropriate store call to action once availability is confirmed; otherwise use **Coming soon**. Hold the ending long enough to read. |

The final edit will show review as a real step. Avoid absolute detection or
security promises; the code explicitly requires users to review automatic
results. Keep price and Pro details out of the main film so it stays focused on
the core benefit.

## Assets and capture

- Use the existing app icon as the brand source.
- Existing photo pairs are in `assets/images/`; PDF originals and protected
  pairs are in `assets/onboarding/`. The repository identifies these as synthetic
  demonstration media.
- The bundled `video_before_after.mp4` is 480 × 540, 20 fps, and 8.1 seconds,
  without an audio stream. It is a useful reference, but should be replaced for
  the final high-resolution hero scene. Its separate asset provenance must
  travel with any reused derivative.
- Flutter, Node, Python, FFmpeg, and FFprobe are installed locally.
- Flutter detects a connected physical iPhone. A usable iOS simulator runtime
  is not currently available. Native capture on the connected device is a
  candidate, not yet verified.
- First capture step: confirm the app can launch and the chosen fictional demo
  files can be used. Capture clean photo, video, and PDF states. If native
  capture cannot be automated, render the real Flutter screen widgets using
  controlled demo state and clearly distinguish any conceptual motion from
  actual app interaction. Ask the user only for a device action that cannot be
  performed from the workspace.

## Production workflow

1. Confirm placement and release availability; otherwise prepare a provisional
   vertical concept with a Coming soon end card.
2. Create a compact visual style frame and lock the scene copy above.
3. Prepare fictional demo media and capture or render the actual app screens.
4. Build the animation in a separate, reproducible promo project. Keep app
   behavior and the user's existing source edits untouched.
5. Animate close-ups, mask reveals, screen transitions, typography, and the
   closing brand moment. Add sound design aligned to the picture.
6. Render a review cut, inspect key frames and the complete playback, and check
   small-screen legibility, pacing, visual accuracy, audio, and ending hold.
7. Export the finished master and a 10–12-second cutdown; include the editable
   source, render instructions, and asset credits.

## Confirmed Reddit delivery

- A 25-second master, 1080 × 1350 (4:5) at 30 fps, H.264 MP4.
- A 10-second cutdown in the same format.
- A clean cover image, editable animation source, and reproduction instructions.
- Additional framing for a website or store listing once its placement is
  known. A store-listing version needs placement-specific footage and copy.

## Confirmed inputs and production choices

1. First placement: Reddit. Chosen master: 4:5 for the feed, with readable copy
   carrying the story when audio is muted.
2. The app is published on both platforms; both supplied store listings were
   checked. The ending says App Store and Google Play, with the links included
   in `promo/reddit-post.md`.
3. The low-resolution bundled video is retained in a compact composition. It
   was not replaced with new HD footage. The still-photo and PDF hero assets
   retain their existing higher resolution.
4. The final scene timings are 0–4.8 seconds (photo benefit), 4.8–9 (photo
   editor), 9–13.6 (video), 13.6–18.4 (PDF), 18.4–21.4 (on-device), and
   21.4–25 (store availability).

Concept, copy, asset preparation, capture setup, animation, editing, sound
design, and rendering are agent-owned. Audio is original synthesis. No paid
stock, music purchase, external posting, or device recording was needed.
