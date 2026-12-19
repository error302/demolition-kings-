#!/usr/bin/env python3
"""Generate the Demolition King sound library as original waveforms.

Every sound is made in code from sines, seeded noise, and simple filters.
No outside samples are used. Rerun with: python source_art/build_sound_library.py
Writes mono 22.05 kHz 16-bit WAV files into assets/audio/ and prints a manifest.
Existing project files are left alone; only the "lib_" prefix files are made.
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
SEED = 20261211
manifest = {}
CHORDS = [(196.0, 246.94, 293.66), (174.61, 220.0, 261.63),
          (146.83, 174.61, 220.0), (164.81, 196.0, 246.94)]
BASS = [98.0, 98.0, 110.0, 87.31]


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


def impact(rng, partials, decay, scrape, noise_amp, dur=0.6, thump_hz=0.0, thump_amp=0.0):
    n = round(RATE * dur)
    out = []
    state = 0.0
    prev_noise = 0.0
    for i in range(n):
        t = i / RATE
        env = math.exp(-decay * t) * min(1.0, t / 0.002)
        base = sum(tone(hz * rng.uniform(0.985, 1.015), t) * amp for hz, amp in partials)
        noise = rng.uniform(-1, 1)
        sc = scrape * (0.7 * noise + 0.3 * prev_noise) * math.exp(-(decay + 6) * t)
        prev_noise = noise
        click = noise_amp * noise * math.exp(-90 * t)
        thump = thump_amp * tone(thump_hz, t) * math.exp(-14 * t) if thump_hz else 0.0
        out.append(env * (base + sc) + click + thump)
    return out


def crack(rng, dur, bursts, decay=30.0):
    n = round(RATE * dur)
    out = []
    last = 0
    for i in range(n):
        t = i / RATE
        v = 0.0
        for onset, gain in bursts:
            age = t - onset
            if age >= 0:
                noise = rng.uniform(-1, 1)
                v += gain * (noise - last * 0.35) * math.exp(-decay * age) * min(1.0, age / 0.001)
                last = noise
        out.append(v)
    return out


def rumble(rng, dur, cutoff):
    n = round(RATE * dur)
    out = []
    state = 0.0
    coeff = 1.0 - math.exp(-2 * math.pi * cutoff / RATE)
    for i in range(n):
        t = i / RATE
        fade = min(1.0, t / 0.05) * min(1.0, max(0.0, (dur - t) / 0.15))
        state = lp(state, rng.uniform(-1, 1), coeff)
        out.append(fade * state * 1.6)
    return out


def chime_notes(notes, dur=0.5, decay=18.0):
    n = round(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        v = 0.0
        for onset, hz, gain in notes:
            age = t - onset
            if age >= 0:
                v += gain * tone(hz, age) * math.exp(-decay * age) * min(1.0, age / 0.002)
                v += 0.35 * gain * tone(hz * 2.76, age) * math.exp(-(decay + 14) * age)
        out.append(v)
    return out


def loop_wave(kind, seconds=2.0):
    n = round(RATE * seconds)
    out = []
    # Filter state for the noise bed in tracks_loop and ambience_loop.
    # Both stay at 0.0 for the tone-only kinds.
    state_a = 0.0
    state_b = 0.0
    rng = random.Random(SEED + zlib.crc32(kind.encode()) % 100000)
    for i in range(n):
        t = i / RATE
        if kind == "engine_idle":
            v = 0.45 * tone(42, t) + 0.3 * tone(84, t) + 0.16 * tone(126, t) + 0.10 * tone(210, t)
            v *= 0.85 + 0.15 * tone(0.7, t)
        elif kind == "tracks_loop":
            pulse = max(0.0, tone(9, t)) ** 6
            v = 0.22 * tone(38, t) + pulse * (0.25 * tone(180, t) + 0.18 * tone(360, t))
            state_a = lp(state_a, rng.uniform(-1, 1), 0.08)
            v += 0.12 * state_a
        elif kind == "winch_loop":
            v = 0.22 * tone(110, t) + 0.15 * tone(220, t) + 0.08 * tone(330 * (1 + 0.02 * tone(1.5, t)), t)
        elif kind == "ambience_loop":
            state_a = lp(state_a, rng.uniform(-1, 1), 0.01)
            state_b = lp(state_b, rng.uniform(-1, 1), 0.003)
            v = 0.5 * state_a + 0.5 * state_b + 0.05 * tone(220, t) * tone(0.13, t)
        elif kind == "music_menu":
            idx = int(t * 0.5) % len(CHORDS)
            fade_in = min(1.0, (t - int(t * 0.5) * 2.0) / 0.4)
            fade_out = min(1.0, max(0.0, (2.0 - (t % 2.0)) / 0.5))
            v = sum(0.10 * tone(hz, t) for hz in CHORDS[idx]) * min(fade_in, fade_out)
            v += 0.04 * tone(CHORDS[idx][0] * 2, t)
        elif kind == "music_game":
            idx = int(t * 0.5) % len(BASS)
            fade = min(1.0, (t % 2.0) / 0.2) * min(1.0, max(0.0, (2.0 - (t % 2.0)) / 0.3))
            v = 0.22 * tone(BASS[idx], t) + 0.10 * tone(BASS[idx] * 2, t) + 0.05 * tone(BASS[idx] * 3, t)
            v *= fade
        else:
            raise ValueError("unknown loop kind: " + kind)
        out.append(v)
    # Crossfade the tail into the head so the loop joins with no click
    # and no dip. The last fade_n samples blend the tail with the head
    # samples that follow them on the next pass (equal-power gains, so
    # the loudness stays steady). Those head samples are then dropped,
    # so the file starts just after them and ends just before them:
    # the wrap joins two neighbouring samples, and the blend is a
    # half-and-half mix in the middle, so the signal is continuous.
    fade_n = min(len(out) // 4, RATE // 5)  # up to 0.2 s each side
    if fade_n > 1:
        total = len(out)
        tail = []
        for i in range(fade_n):
            frac = i / (fade_n - 1)
            gain_tail = math.cos(0.5 * math.pi * frac)
            gain_head = math.sin(0.5 * math.pi * frac)
            tail.append(out[total - fade_n + i] * gain_tail + out[i] * gain_head)
        out = out[fade_n:total - fade_n] + tail
    return out


def normalize(samples, target=0.82):
    peak = max(1e-9, max(abs(x) for x in samples))
    return [x * target / peak for x in samples]


# ---- Destruction impacts: 5 materials x 3 variations = 15 ----
materials = {
    "brick": ([(92, .42), (180, .25), (330, .14)], 12, .35, .26, 70, .38),
    "concrete": ([(58, .5), (118, .3), (240, .16)], 9, .12, .30, 55, .55),
    "stone": ([(65, .4), (138, .24), (300, .13)], 14, .30, .22, 62, .30),
    "timber": ([(116, .45), (228, .22), (340, .15)], 20, .25, .18, 120, .22),
    "steel": ([(320, .36), (540, .2), (880, .16), (1420, .1)], 11, .12, .10, 0, 0),
    "glass": ([(1750, .2), (2600, .15), (3100, .1)], 30, .05, .25, 0, 0),
}
for mat, (partials, decay, scrape, noise_amp, thump_hz, thump_amp) in materials.items():
    for v in range(3):
        rng = random.Random(SEED + v * 7919 + len(mat) * 131)
        if mat == "glass":
            bursts = [(0.0, 0.9), (0.012, 0.6), (0.03, 0.45), (0.06, 0.3)]
            samples = crack(rng, 0.45, bursts, decay=32)
            samples = [a + 0.5 * b for a, b in zip(samples, impact(rng, partials, decay, scrape, noise_amp, dur=0.45))]
        else:
            samples = impact(rng, partials, decay, scrape, noise_amp, dur=0.7,
                             thump_hz=thump_hz, thump_amp=thump_amp)
        save("lib_%s_hit_%d" % (mat, v), normalize(samples, 0.8), "%s impact variation %d" % (mat, v))

# ---- Breaks and collapse: 4 x 3 = 12 ----
break_specs = {
    "brick_break": (1.1, [(0, .9), (.04, .8), (.1, .65), (.25, .45), (.45, .3)], 20, 160),
    "concrete_break": (1.4, [(0, .9), (.05, .7), (.12, .8), (.3, .55), (.55, .4)], 16, 120),
    "timber_break": (0.9, [(0, .9), (.04, .75), (.11, .5), (.22, .35)], 24, 300),
    "steel_bend": (1.1, [(0, .5), (.15, .4), (.4, .3)], 6, 800),
    "glass_shatter": (0.8, [(0, .9), (.01, .7), (.025, .6), (.05, .45), (.1, .3)], 34, 1200),
}
for name, (dur, bursts, decay, glow) in break_specs.items():
    for v in range(3):
        rng = random.Random(SEED + v * 104729 + glow)
        samples = crack(rng, dur, bursts, decay=decay)
        samples = [a + 0.55 * b for a, b in zip(samples, rumble(rng, dur, glow if glow < 900 else 500))]
        save("lib_%s_%d" % (name, v), normalize(samples, 0.85), "%s variation %d" % (name, v))

# ---- Falling debris: rubble x 3 ----
for v in range(3):
    rng = random.Random(SEED + v * 31337 + len("rubble") * 977)
    dur = 0.55
    samples = []
    state = 0.0
    coeff = 1.0 - math.exp(-2 * math.pi * 700 / RATE)
    for i in range(round(RATE * dur)):
        t = i / RATE
        state = lp(state, rng.uniform(-1, 1), coeff)
        env = math.exp(-7 * t)
        samples.append(state * 1.8 * env + tone(90 + v * 40, t) * 0.18 * math.exp(-16 * t))
    save("lib_rubble_%d" % v, normalize(samples, 0.75), "falling rubble variation %d" % v)

# ---- Machinery one-shots: hydraulic 3, chain 3 = 6 ----
for v in range(3):
    rng = random.Random(SEED + v * 99991)
    samples = [0.4 * tone(150 + v * 30, i / RATE) * math.exp(-4 * i / RATE) + 0.2 * rng.uniform(-1, 1) * math.exp(-9 * i / RATE)
               for i in range(round(RATE * 0.7))]
    save("lib_hydraulic_%d" % v, normalize(samples, 0.7), "hydraulic variation %d" % v)
for v in range(3):
    rng = random.Random(SEED + v * 4243)
    samples = []
    for i in range(round(RATE * 0.5)):
        t = i / RATE
        tick = max(0.0, tone(13 + v * 2, t)) ** 14
        samples.append(tick * (0.4 * tone(1500 + v * 200, t) + 0.25 * tone(2400, t)) * math.exp(-3 * t))
    save("lib_chain_rattle_%d" % v, normalize(samples, 0.65), "chain rattle variation %d" % v)

# ---- Collapse rumble bed x3 ----
for v in range(3):
    rng = random.Random(SEED + v * 55501)
    dur = 2.2 + v * 0.3
    samples = rumble(rng, dur, 130 + v * 30)
    samples = [a + 0.5 * tone(42 + v * 6, i / RATE) * math.exp(-2.2 * i / RATE) for i, a in enumerate(samples)]
    save("lib_collapse_rumble_%d" % v, normalize(samples, 0.85), "collapse rumble variation %d" % v)

# ---- Engine start / shutdown ----
def engine_sweep(rng, dur, f0, f1, chugs):
    n = round(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        f = f0 + (f1 - f0) * (t / dur)
        env = min(1.0, t / 0.06) * min(1.0, max(0.0, (dur - t) / 0.18))
        v = 0.5 * tone(f, t) + 0.3 * tone(f * 2, t) + 0.16 * tone(f * 3, t)
        chug = max(0.0, tone(9, t)) ** 8 if chugs else 0.0
        v = v * (0.55 + 0.45 * chug) + 0.12 * rng.uniform(-1, 1) * (1.0 if chugs else 0.4)
        out.append(v * env * 0.8)
    return out

rng = random.Random(SEED + 777)
save("lib_engine_start", normalize(engine_sweep(rng, 0.9, 38, 92, True), 0.8), "engine start")
rng = random.Random(SEED + 778)
save("lib_engine_shutdown", normalize(engine_sweep(rng, 0.7, 88, 34, False), 0.75), "engine shutdown")

# ---- Turret slew x3 ----
for v in range(3):
    rng = random.Random(SEED + v * 3131)
    dur = 0.8
    samples = []
    state = 0.0
    coeff = 1.0 - math.exp(-2 * math.pi * 500 / RATE)
    for i in range(round(RATE * dur)):
        t = i / RATE
        state = lp(state, rng.uniform(-1, 1), coeff)
        env = min(1.0, t / 0.08) * min(1.0, max(0.0, (dur - t) / 0.2))
        am = 0.75 + 0.25 * tone(2.2 + v * 0.4, t)
        samples.append(env * state * 1.5 * am + env * 0.08 * tone(170 + v * 25, t))
    save("lib_slew_%d" % v, normalize(samples, 0.7), "slew variation %d" % v)

# ---- Blade scrape x3 ----
for v in range(3):
    rng = random.Random(SEED + v * 9999)
    dur = 0.7
    samples = []
    prev = 0.0
    for i in range(round(RATE * dur)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        hp = noise - prev * 0.72
        prev = noise
        env = min(1.0, t / 0.03) * math.exp(-1.6 * t)
        grind = 0.6 + 0.4 * tone(6 + v * 2, t)
        samples.append(env * hp * grind * 1.1 + env * 0.15 * tone(420 + v * 90, t))
    save("lib_blade_scrape_%d" % v, normalize(samples, 0.7), "blade scrape variation %d" % v)

# ---- Reverse beep x3 ----
for v in range(3):
    dur = 0.95
    samples = []
    for i in range(round(RATE * dur)):
        t = i / RATE
        gate = 1.0 if (t % 0.32) < 0.16 else 0.0
        env = min(1.0, t / 0.01) * min(1.0, max(0.0, (dur - t) / 0.05))
        f = 840 + v * 60
        samples.append(env * gate * (0.5 * tone(f, t) + 0.18 * tone(f * 3, t)))
    save("lib_reverse_beep_%d" % v, normalize(samples, 0.65), "reverse beep variation %d" % v)

# ---- Glass landing shards x3 ----
for v in range(3):
    rng = random.Random(SEED + v * 27183)
    bursts = [(0.0, 0.55), (0.015, 0.4), (0.035, 0.25)]
    save("lib_glass_land_%d" % v, normalize(crack(rng, 0.3, bursts, decay=42), 0.7), "glass landing variation %d" % v)

# ---- Interface + achievement stings ----
save("lib_ui_back", normalize(chime_notes([(0.0, 660, .45), (0.07, 440, .4)], dur=0.35, decay=24), 0.6), "ui_back")
save("lib_achievement_perfect", normalize(chime_notes([(0.0, 1046, .5), (0.09, 1568, .45)], dur=0.6, decay=18), 0.7), "achievement perfect")
save("lib_achievement_chain", normalize(chime_notes([(0.0, 880, .5), (0.08, 1174, .45), (0.16, 1568, .4)], dur=0.7, decay=16), 0.72), "achievement chain")
samples = chime_notes([(0.0, 659, .5), (0.1, 988, .5), (0.2, 1318, .5), (0.3, 1975, .45)], dur=1.0, decay=14)
samples = [a + 0.4 * tone(98, i / RATE) * math.exp(-6 * i / RATE) for i, a in enumerate(samples)]
save("lib_achievement_major", normalize(samples, 0.78), "achievement major")

# ---- Loops: 6 (only loops that player code plays) ----
for kind, target in (("engine_idle", 0.75), ("tracks_loop", 0.75), ("winch_loop", 0.75),
                       ("ambience_loop", 0.75), ("music_menu", 0.75), ("music_game", 0.7)):
    save("lib_loop_" + kind, normalize(loop_wave(kind, 4.0), target), "loop: %s" % kind)

# ---- Interface: confirm click = 1 ----
save("lib_ui_confirm", normalize(chime_notes([(0.0, 880, .5), (0.06, 1320, .4)], dur=0.4, decay=22), 0.65), "ui_confirm")

total = len(manifest)
by_prefix = {}
for name in manifest:
    key = name.split("_")[1] if name.startswith("lib_") and "_" in name[4:] else "other"
    by_prefix[key] = by_prefix.get(key, 0) + 1
print(json.dumps({"total_new": total, "by_group": by_prefix}, indent=2))
Path("build/sound-library-manifest.json").parent.mkdir(exist_ok=True)
Path("build/sound-library-manifest.json").write_text(json.dumps(manifest, indent=2))
