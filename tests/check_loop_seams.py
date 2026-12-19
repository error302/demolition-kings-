#!/usr/bin/env python3
"""Measure seam clicks and silence for every generated loop file.

Also checks the sha256 fingerprint of every lib_*.wav file against
tests/sound_fingerprints.txt. A changed sound file fails here, so a
change in the generator, in Python, or in the files themselves is
caught with the file named. Regenerate the fingerprints only after
a sound change you trust: python tests/make_sound_fingerprints.py
"""
import hashlib
import math
import struct
import sys
import wave
from pathlib import Path

RATE = 22050
FILES = sorted(Path("assets/audio").glob("lib_loop*.wav"))


def load(path):
    with wave.open(str(path), "rb") as w:
        n = w.getnframes()
        raw = w.readframes(n)
        return [v / 32768.0 for v in struct.unpack("<%dh" % n, raw)]


def rms(xs):
    return math.sqrt(sum(x * x for x in xs) / max(1, len(xs)))


bad = 0
for path in FILES:
    s = load(path)
    n = len(s)
    steps = [abs(s[i + 1] - s[i]) for i in range(n - 1)]
    typical = sorted(steps)[len(steps) // 2] if steps else 0.0
    p99 = sorted(steps)[int(len(steps) * 0.99)] if steps else 0.0
    seam_jump = abs(s[0] - s[-1]) if n else 0.0
    head = rms(s[: RATE // 10])          # first 100 ms
    tail = rms(s[-RATE // 10:])          # last 100 ms
    body = rms(s[n // 4: 3 * n // 4])    # middle half
    # longest run of (near-)silent samples anywhere in first/last 100 ms
    def longest_quiet(xs):
        best = cur = 0
        for x in xs:
            cur = cur + 1 if abs(x) < 0.001 else 0
            best = max(best, cur)
        return best
    quiet_head = longest_quiet(s[: RATE // 10])
    quiet_tail = longest_quiet(s[-RATE // 10:])
    click_ratio = seam_jump / max(typical, 1e-9)
    quiet_ratio = min(head, tail) / max(body, 1e-9)
    # Click: the jump across the seam must look like a normal sample step.
    # Silence: the first and last 100 ms must be as loud as the body.
    # Long quiet runs inside the file (between chain ticks) are normal
    # for some loops, so they are reported only. The whole-loop RMS is
    # the body reference: a fade must not make the ends much quieter.
    body_all = rms(s)
    is_bad = (seam_jump > 0.08 and seam_jump > 4 * p99) or head / max(body_all, 1e-9) < 0.35 or tail / max(body_all, 1e-9) < 0.35
    bad += 1 if is_bad else 0
    print(
        "%-34s %s seam_jump=%.4f (%.1fx median step, %.2fx p99 step) "
        "rms_head=%.4f rms_tail=%.4f rms_body=%.4f head/body=%.2f tail/body=%.2f "
        "quiet_head=%dms quiet_tail=%dms first=%.4f last=%.4f"
        % (
            path.name, "BAD " if is_bad else "ok  ", seam_jump, click_ratio,
            seam_jump / max(p99, 1e-9), head, tail, body,
            head / max(body, 1e-9), tail / max(body, 1e-9),
            quiet_head * 1000 // RATE, quiet_tail * 1000 // RATE, s[0], s[-1],
        )
    )
print("files=%d bad=%d" % (len(FILES), bad))

# Fingerprint check: one sha256 per generated sound file.
fp_path = Path(__file__).with_name("sound_fingerprints.txt")
expected = {}
if fp_path.exists():
    for line in fp_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) == 2:
            expected[parts[1]] = parts[0]
changed = []
for path in sorted(Path("assets/audio").glob("lib_*.wav")):
    now = hashlib.sha256(path.read_bytes()).hexdigest()
    if expected.get(path.name) != now:
        changed.append(path.name)
        print("CHANGED %s fingerprint differs from tests/sound_fingerprints.txt" % path.name)
missing_fp = [name for name in expected
              if not (Path("assets/audio") / name).exists()]
for name in missing_fp:
    print("MISSING %s listed in fingerprints but file is gone" % name)
print("fingerprints=%d changed=%d" % (len(expected), len(changed) + len(missing_fp)))
sys.exit(1 if bad or changed or missing_fp else 0)
