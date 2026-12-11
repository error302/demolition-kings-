from pathlib import Path
import math, random, struct, wave
base = Path("assets/audio")
rate = 22050
rng = random.Random(413)
def save(name, samples):
    with wave.open(str(base / f"{name}.wav"), "wb") as audio:
        audio.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        audio.writeframes(b"".join(struct.pack("<h", round(max(-1, min(1, x)) * 32767)) for x in samples))
def tone(hz,t): return math.sin(math.tau * hz * t)
for name, partials, decay, scrape in [
    ("stone_contact", [(65,.36),(134,.21),(292,.12)], 21, .40),
    ("timber_contact", [(124,.42),(233,.20),(341,.14)], 26, .31),
    ("steel_contact", [(327,.34),(534,.18),(870,.16),(1411,.10)], 13, .16),
]:
    samples=[]
    prev=0
    for i in range(round(rate*.38)):
        t=i/rate
        noise = rng.uniform(-1,1)
        samples.append(min(1,t/.0025)*math.exp(-decay*t)*(sum(tone(hz,t)*amp for hz,amp in partials)+scrape*(.75*noise+.25*prev)*math.exp(-17*t)))
        prev=noise
    save(name,samples)
save("crawler_tracks", [.22*tone(36,i/rate)+.11*tone(72,i/rate)+.17*max(0,tone(18,i/rate))**7*tone(108,i/rate) for i in range(rate)])
save("cable_winch", [.18*tone(110,i/rate)+.13*tone(220,i/rate)+.07*tone(330,i/rate)*(0.7+0.3*tone(9,i/rate)) for i in range(rate)])

# Offset each short chime so a released pane sounds like several scattering fragments.
samples = []
for i in range(round(rate * .31)):
    t = i / rate
    crack = rng.uniform(-1, 1) * .42 * math.exp(-110 * t) * min(1, t / .001)
    chimes = 0.0
    for onset, hz, gain in ((0, 1750, .23), (.013, 2600, .18), (.028, 3140, .14), (.057, 2110, .11)):
        age = t - onset
        if age >= 0.0:
            chimes += gain * tone(hz, age) * min(1, age / .001) * math.exp(-32 * age)
    samples.append(crack + chimes)
save("glass_contact", samples)
