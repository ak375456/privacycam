# Revision 2 — dramatic, playful, and conversational

The opening is phrased around hiding details **before sharing**, matching the
current camera → analysis → editing flow. The revision replaces the sales
ending with a quiet introduction to the app and removes pricing/purchase copy.

| Time | Beat | Picture |
| --- | --- | --- |
| 0–3.8 s | “What if your photos could keep a secret?” / “Before you share them.” | Staggered type and a photo revealing real exported face masks. |
| 3.8–6.4 s | “All the editing. On your device.” | Actual Flutter editor; no media upload for processing. |
| 6.4–9 s | “Open source. Peek inside.” | The actual source URL and a short code excerpt from `DetectionService`. |
| 9–12 s | “Some faces aren't for the feed.” | Face masks appear in a staggered rhythm on the fictional group photo. |
| 12–14.8 s | “Your car. Not your number plate.” | A close-up plate receives pixelation. |
| 14.8–17.5 s | “That tiny QR code? Yep. That too.” | A crisp fictional QR gets a solid mask. |
| 17.5–21.8 s | “Not just faces. The whole person.” | Both fictional children's bodies are pixelated using actual app exports. |
| 21.8–26.1 s | “PDFs have secrets, too.” | A protected document replaces exposed names, numbers, and other details. |
| 26.1–30 s | “That's PrivacyCam.” | Protected-photo collage and quiet iOS / Android / open-source availability. |

The 15-second edit retains all nine beats with faster pacing. Outputs are
under `promo/output/v2/`; the previous files remain separate.

The new children image is synthetic, generated with the built-in image tool;
the exact prompt is saved under `promo/assets/children-imagegen-prompt-v2.txt`.
Face, QR, and whole-body masks use the app's actual `ExportService` and
explicit fictional fixture bounds, rather than a claim of automatic detection
performance. The preparation harness passed.

Public source was checked at https://github.com/ak375456/privacycam. The
wording invites inspection and does not equate open source with an absolute
guarantee that no third-party diagnostic traffic can occur.
