#!/usr/bin/env python3
"""Write tests/sound_fingerprints.txt with the sha256 of every lib_*.wav.

Run this only after a sound change you trust. The standard run checks
the fingerprints in tests/check_loop_seams.py and fails if a sound
file has changed.
"""
import hashlib
from pathlib import Path

files = sorted(Path("assets/audio").glob("lib_*.wav"))
rows = []
for path in files:
    rows.append("%s  %s" % (hashlib.sha256(path.read_bytes()).hexdigest(), path.name))
body = "\n".join(rows) + "\n"
header = (
    "# Fingerprint of every generated sound file in assets/audio/lib_*.wav.\n"
    "# tests/check_loop_seams.py checks these hashes and fails if any file\n"
    "# changes. Regenerate only after a sound change you trust:\n"
    "#   python tests/make_sound_fingerprints.py\n"
)
Path(__file__).with_name("sound_fingerprints.txt").write_text(
    header + body, encoding="utf-8"
)
print("wrote %d fingerprints" % len(rows))
