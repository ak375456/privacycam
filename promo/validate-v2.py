"""Decode both deliverables and record the checks that matter for upload."""
from pathlib import Path
import hashlib
import json
import re
import subprocess

output = Path(__file__).resolve().parent / "output" / "v2"
results = []
for filename, seconds in [("privacycam-reddit-v2-30s.mp4", 30), ("privacycam-reddit-v2-15s.mp4", 15)]:
    file = output / filename
    probe = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-count_frames", "-show_streams", "-show_format", "-of", "json", str(file)
    ]))
    video = next(s for s in probe["streams"] if s["codec_type"] == "video")
    audio = next(s for s in probe["streams"] if s["codec_type"] == "audio")
    assert video["codec_name"] == "h264"
    assert (video["width"], video["height"]) == (1080, 1350)
    assert video["r_frame_rate"] == "30/1"
    assert video["pix_fmt"] == "yuv420p"
    assert int(video["nb_read_frames"]) == seconds * 30
    assert abs(float(probe["format"]["duration"]) - seconds) < .05
    assert audio["codec_name"] == "aac" and int(audio["sample_rate"]) == 48000 and audio["channels"] == 2
    scan = subprocess.run([
        "ffmpeg", "-hide_banner", "-nostats", "-i", str(file),
        "-vf", "blackdetect=d=0.08:pix_th=0.06", "-af", "volumedetect", "-f", "null", "-"
    ], capture_output=True, text=True, check=True).stderr
    black = re.findall(r"black_start:[^\n]+", scan)
    assert not black, black
    peak = float(re.search(r"max_volume: (-?[\d.]+) dB", scan).group(1))
    assert peak < -1
    raw = file.read_bytes()
    assert 0 < raw.find(b"moov") < raw.find(b"mdat"), "Fast-start atom ordering"
    result = {
        "file": filename, "duration_seconds": seconds, "dimensions": [1080, 1350],
        "fps": 30, "decoded_frames": int(video["nb_read_frames"]), "video": "H.264 / yuv420p",
        "audio": "AAC stereo / 48 kHz", "audio_peak_dbfs": peak,
        "black_segments": black, "fast_start": True, "full_decode_passed": True,
        "bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest(),
    }
    results.append(result)
    print(f"PASS {filename}: {seconds}s, {seconds * 30} decoded frames, peak {peak} dBFS")
(output / "validation.json").write_text(json.dumps({
    "client_date": "2026-10-20", "deliverables": results,
    "screen_capture": "Existing real Flutter widget captures from capture_screens_test.dart",
    "demo_exports": "flutter test --no-pub promo/prepare_demo_assets_test.dart — passed; real ExportService used",
    "limits": "Fictional demo media. Face, QR, and whole-body masks use the actual ExportService with manual fixture bounds. No live camera redaction, detection benchmark, or blanket network guarantee is claimed."
}, indent=2) + "\n")
