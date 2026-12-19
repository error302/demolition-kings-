#!/usr/bin/env python3
"""Generate the TNT sound set as original waveforms.

Same synthesis approach as build_sound_library.py: seeded noise, sines and
simple filters, no outside samples. Writes mono 22.05 kHz 16-bit WAVs into
assets/audio/ with the lib_ prefix, so the existing library is untouched.

Rerun with: python source_art/build_tnt_audio.py
"""
import json
import math
import random
import struct
import wave
import zlib
from pathlib import Path

OUT = Path("assets/audio")
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050
SEED = 20261219
manifest = {}


def clamp(x):
    return max(-1.0, min(1.0, x))


def tone(hz, t):
    return math.sin(math.tau * hz * t)


def lp(state, x, coeff):
    return state + coeff * (x - state)


def save(name, samples, note=""):
    path = OUT / (name + ".wav")
    with wave.open(str(path), "wb") as audio:
        audio.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        audio.writeframes(b"".join(struct.pack("<h", round(clamp(x) * 32767)) for x in samples))
    peak = max(1e-9, max(abs(x) for x in samples)) if samples else 0.0
    manifest[name] = {"seconds": round(len(samples) / RATE, 3), "peak": round(peak, 3), "note": note}
    return len(samples) / RATE


def normalize(samples, target=0.82):
    peak = max(1e-9, max(abs(x) for x in samples))
    return [x * target / peak for x in samples]


def explosion(rng, dur=1.35, size=1.0):
    """A blast: sharp crack, low thump, then a rolling noise tail."""
    n = round(RATE * dur)
    out = []
    body = 0.0
    air = 0.0
    for i in range(n):
        t = i / RATE
        # Initial crack: very fast decay, bright.
        crack = rng.uniform(-1, 1) * math.exp(-120 * t) * 0.9
        # Low thump that drops in pitch as the pressure wave passes.
        thump_hz = (58.0 - 26.0 * min(1.0, t / 0.35)) * size
        thump = tone(thump_hz, t) * math.exp(-7.5 * t) * 0.95
        # Rolling tail: low-passed noise with a slow decay.
        body = lp(body, rng.uniform(-1, 1), 0.045)
        air = lp(air, rng.uniform(-1, 1), 0.012)
        tail = (body * 0.85 + air * 0.55) * math.exp(-2.6 * t) * min(1.0, t / 0.012)
        # A little mid-range grit so it reads on phone speakers.
        grit = rng.uniform(-1, 1) * math.exp(-16 * t) * 0.22
        out.append(crack + thump + tail + grit)
    return out


def fuse(rng, dur=0.55):
    """A short hissing fuse before the blast."""
    n = round(RATE * dur)
    out = []
    state = 0.0
    for i in range(n):
        t = i / RATE
        state = lp(state, rng.uniform(-1, 1), 0.35)
        env = min(1.0, t / 0.04) * min(1.0, max(0.0, (dur - t) / 0.06))
        # Rising hiss with a faint crackle.
        crackle = 1.0 if rng.random() < 0.012 else 0.0
        out.append(env * (state * 0.55 + crackle * rng.uniform(-1, 1) * 0.5))
    return out


def chime(notes, dur=0.6, decay=16.0):
    n = round(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        v = 0.0
        for onset, hz, gain in notes:
            age = t - onset
            if age >= 0:
                v += gain * tone(hz, age) * math.exp(-decay * age) * min(1.0, age / 0.002)
                v += 0.3 * gain * tone(hz * 2.76, age) * math.exp(-(decay + 12) * age)
        out.append(v)
    return out


rng = random.Random(SEED)

# Three blast variations so repeated detonations do not sound identical.
for v in range(3):
    save("lib_tnt_blast_%d" % v, normalize(explosion(rng, 1.35, 1.0 - v * 0.06), 0.92),
         "tnt blast variation %d" % v)

save("lib_tnt_fuse", normalize(fuse(rng, 0.55), 0.55), "tnt fuse hiss")
save("lib_tnt_arm", normalize(chime([(0.0, 740, 0.5), (0.07, 1110, 0.4)], dur=0.35, decay=22), 0.6),
     "tnt armed click")

print(json.dumps({"total_new": len(manifest), "files": sorted(manifest)}, indent=2))
Path("build/tnt-audio-manifest.json").parent.mkdir(exist_ok=True)
Path("build/tnt-audio-manifest.json").write_text(json.dumps(manifest, indent=2))
