"""Original background music in a traditional Khmer style (pinpeat / mahori
flavour), synthesised from scratch. Standard library only:

    python3 tools/audio/build_music.py

Writes audio/music/*.wav (22.05 kHz mono). These are ORIGINAL compositions:
pentatonic melodies, roneat (xylophone) octave rolls, khim (dulcimer), tro
(fiddle), khloy (flute), skor (drum) and chhing (small cymbals) - imitated with
simple synthesis. They are not recordings of real songs or real instruments.
For release, consider commissioning or licensing real Khmer musicians.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "audio", "music")

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def freq(name):
    """'A4' -> 440 Hz, 'C#5' supported."""
    n = NOTE[name[0]] + (1 if "#" in name else 0)
    octave = int(name[-1])
    midi = 12 * (octave + 1) + n
    return 440.0 * 2 ** ((midi - 69) / 12)


def parse(bars):
    """'B4:1 A4:.5 | ...' -> list of (beat, note, beats). '-' is a rest."""
    out, beat = [], 0.0
    for tok in bars.replace("|", " ").split():
        name, d = tok.split(":")
        d = float(d)
        if name != "-":
            out.append((beat, name, d))
        beat += d
    return out, beat


class Mix:
    def __init__(self, seconds):
        self.n = int(seconds * RATE)
        self.buf = [0.0] * self.n

    def add(self, start, samples, gain):
        i0 = int(start * RATE)
        for i, s in enumerate(samples):
            j = i0 + i
            if j >= self.n:
                break
            self.buf[j] += s * gain


# --- instruments -----------------------------------------------------------------

def roneat(f, length=1.4):
    """Wooden xylophone bar: strong fundamental, quick bright overtone, mallet click."""
    rnd = random.Random(int(f))
    n = int(length * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        s = math.sin(math.tau * f * t) * math.exp(-t * 5.5)
        s += 0.35 * math.sin(math.tau * f * 3.93 * t) * math.exp(-t * 22)
        s += 0.12 * math.sin(math.tau * f * 2 * t) * math.exp(-t * 11)
        s += 0.25 * (rnd.random() * 2 - 1) * math.exp(-t * 400)
        out.append(s)
    return out


def khim(f, length=1.8):
    """Hammered dulcimer string: Karplus-Strong plucked string."""
    rnd = random.Random(int(f * 3))
    period = max(2, int(RATE / f))
    ring = [rnd.random() * 2 - 1 for _ in range(period)]
    prev = 0.0
    for k in range(period):   # soften the hammer
        ring[k] = prev = 0.6 * ring[k] + 0.4 * prev
    out = []
    idx = 0
    for _ in range(int(length * RATE)):
        a = ring[idx]
        b = ring[(idx + 1) % period]
        ring[idx] = 0.497 * (a + b)
        out.append(a)
        idx = (idx + 1) % period
    return out


def tro(f, length, glide_from=None):
    """Two-string fiddle: bowed harmonics, slow attack, vibrato, small slide into the note."""
    n = int((length + 0.25) * RATE)
    out, phase = [], 0.0
    for i in range(n):
        t = i / RATE
        ff = f
        if glide_from and t < 0.08:
            ff = glide_from + (f - glide_from) * (t / 0.08)
        ff *= 1 + 0.007 * math.sin(math.tau * 5.3 * t) * min(1.0, t / 0.3)
        phase += math.tau * ff / RATE
        s = sum(math.sin(phase * k) / (k ** 1.7) for k in range(1, 6))
        env = min(1.0, t / 0.12) * (1.0 if t < length else math.exp(-(t - length) * 18))
        out.append(s * env * 0.5)
    return out


def khloy(f, length):
    """Bamboo flute: soft sine with breath and delayed vibrato."""
    rnd = random.Random(int(f * 7))
    n = int((length + 0.2) * RATE)
    out, phase, lp = [], 0.0, 0.0
    for i in range(n):
        t = i / RATE
        ff = f * (1 + 0.006 * math.sin(math.tau * 5 * t) * min(1.0, max(0.0, (t - 0.2) / 0.3)))
        phase += math.tau * ff / RATE
        lp = 0.9 * lp + 0.1 * (rnd.random() * 2 - 1)
        s = math.sin(phase) + 0.18 * math.sin(2 * phase) + 0.5 * lp
        env = min(1.0, t / 0.06) * (1.0 if t < length else math.exp(-(t - length) * 14))
        out.append(s * env * 0.6)
    return out


def skor(length=0.5):
    """Barrel drum: pitch-dropping low thump."""
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += math.tau * (60 + 70 * math.exp(-t * 20)) / RATE
        out.append(math.sin(phase) * math.exp(-t * 8))
    return out


def chhing(open_=True):
    """Small cup cymbals: the 'chhing' (open) and 'chhap' (damped) strokes."""
    partials = [(2637, 1.0), (3951, 0.6), (5274, 0.35), (6644, 0.2)]
    decay = 3.0 if open_ else 30.0
    out = []
    for i in range(int((1.2 if open_ else 0.15) * RATE)):
        t = i / RATE
        out.append(sum(a * math.sin(math.tau * p * t) for p, a in partials) * math.exp(-t * decay) / 2.2)
    return out


# --- composition helpers ---------------------------------------------------------------

def play_roneat(mix, melody, spb, start=0.0, gain=0.32):
    """Roneat ek: melody in octaves; long notes become the characteristic tremolo roll."""
    for beat, name, d in melody:
        f = freq(name)
        t0 = start + beat * spb
        if d >= 1.5:
            k = 0
            while k * 0.25 < d - 0.1:
                g = gain * (0.85 if k == 0 else 0.55)
                mix.add(t0 + k * 0.25 * spb, roneat(f, 0.5), g)
                mix.add(t0 + k * 0.25 * spb + 0.01, roneat(f / 2, 0.5), g * 0.6)
                k += 1
        else:
            mix.add(t0, roneat(f), gain)
            mix.add(t0 + 0.01, roneat(f / 2), gain * 0.6)


def play_khim_pattern(mix, roots, spb, start, gain=0.16, pattern=(0, 7, 12, 7, 0, 7, 12, 16)):
    """Broken-chord ripples under the melody, eighth notes, one root per bar."""
    for bar, root in enumerate(roots):
        base = freq(root)
        for k, semi in enumerate(pattern):
            mix.add(start + (bar * 4 + k * 0.5) * spb, khim(base * 2 ** (semi / 12), 1.2), gain * (1.0 if k % 2 == 0 else 0.7))


def play_percussion(mix, bars, spb, start, skor_beats=(0, 2), chhing_beats=(1, 3), gain=1.0, damped=False):
    for bar in range(bars):
        for b in skor_beats:
            mix.add(start + (bar * 4 + b) * spb, skor(), 0.28 * gain)
        for b in chhing_beats:
            mix.add(start + (bar * 4 + b) * spb, chhing(open_=not damped), 0.07 * gain)


def reverb(buf, wet=0.22):
    """Small room: three feedback combs, cosy and soft."""
    out = buf[:]
    for delay, fb in ((int(0.0297 * RATE), 0.62), (int(0.0371 * RATE), 0.58), (int(0.0411 * RATE), 0.55)):
        comb = [0.0] * len(buf)
        for i in range(len(buf)):
            comb[i] = buf[i] + (comb[i - delay] * fb if i >= delay else 0.0)
        for i in range(len(buf)):
            out[i] += comb[i] * wet / 3
    return out


def write(name, mix, loudness=0.14):
    """Normalises to the same average loudness (RMS) so tracks match in game."""
    buf = reverb(mix.buf)
    rms = max(1e-6, math.sqrt(sum(x * x for x in buf) / len(buf)))
    gain = loudness / rms
    fade = int(0.8 * RATE)
    frames = bytearray()
    for i, s in enumerate(buf):
        s = s * gain
        if i < fade:
            s *= i / fade
        if i > len(buf) - fade:
            s *= (len(buf) - i) / fade
        s = math.tanh(s)   # gentle limiter, never above full scale
        frames += struct.pack("<h", int(s * 31000))
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(bytes(frames))
    print(f"{path}  {len(buf) / RATE:.1f}s")


# --- the three pieces ------------------------------------------------------------------

def morning():
    """'Morning in Trapeang Chhuk' - roneat and khim, skor and chhing. G pentatonic, 92 bpm."""
    spb = 60 / 92
    a = ("B4:1 A4:.5 G4:.5 A4:1 B4:1 | D5:1.5 B4:.5 A4:2 | G4:.5 A4:.5 B4:1 D5:.5 E5:.5 D5:1 | B4:2 A4:2 |"
         "E5:1 D5:.5 B4:.5 D5:1 E5:1 | G5:1.5 E5:.5 D5:2 | B4:.5 D5:.5 B4:.5 A4:.5 G4:1 A4:1 | G4:4")
    b = ("D5:1 E5:1 G5:2 | E5:.5 D5:.5 B4:1 A4:2 | B4:1 D5:1 E5:1 D5:1 | B4:4 |"
         "A4:1 B4:.5 A4:.5 G4:1 E4:1 | G4:1.5 A4:.5 B4:2 | D5:.5 B4:.5 A4:.5 G4:.5 A4:1 B4:1 | G4:4")
    roots_a = ["G2", "G2", "G2", "D2", "E2", "G2", "D2", "G2"]
    roots_b = ["G2", "D2", "G2", "G2", "E2", "G2", "D2", "G2"]
    intro = 2   # bars of khim alone
    mix = Mix((intro + 24) * 4 * spb + 3)
    start = intro * 4 * spb
    play_khim_pattern(mix, ["G2", "G2"], spb, 0)
    for k, sec in enumerate((a, b, a)):
        mel, _ = parse(sec)
        play_roneat(mix, mel, spb, start + k * 32 * spb)
    play_khim_pattern(mix, roots_a + roots_b + roots_a, spb, start)
    play_percussion(mix, 24, spb, start)
    write("day_morning_in_trapeang_chhuk", mix)


def lotus_evening():
    """'Evening by the Lotus Pond' - tro fiddle over soft khim. E minor pentatonic, 66 bpm."""
    spb = 60 / 66
    mel = ("E4:2 G4:1 A4:1 | B4:3 A4:1 | G4:1 A4:.5 G4:.5 E4:2 | D4:2 E4:2 |"
           "G4:1.5 A4:.5 B4:1 D5:1 | E5:2 D5:1 B4:1 | A4:1 B4:.5 A4:.5 G4:1 A4:1 | B4:4 |"
           "D5:2 E5:1 D5:1 | B4:1.5 A4:.5 G4:2 | A4:1 G4:1 E4:1 G4:1 | A4:4 |"
           "B4:1 A4:1 G4:1 E4:1 | D4:2 E4:2 | G4:1 A4:.5 G4:.5 E4:1 D4:1 | E4:4")
    notes, beats = parse(mel)
    intro = 2
    mix = Mix((intro * 4 + beats) * spb + 3)
    start = intro * 4 * spb
    roots = ["E2", "E2", "E2", "D2", "E2", "E2", "D2", "E2", "G2", "E2", "E2", "D2", "E2", "E2", "D2", "E2"]
    play_khim_pattern(mix, ["E2", "E2"], spb, 0, 0.14, (0, 7, 12, 15, 19, 15, 12, 7))
    play_khim_pattern(mix, roots, spb, start, 0.12, (0, 7, 12, 15, 19, 15, 12, 7))
    prev = None
    for beat, name, d in notes:
        f = freq(name)
        mix.add(start + beat * spb, tro(f, d * spb * 0.95, prev), 0.26)
        prev = f
    for bar in range(16):
        mix.add(start + bar * 4 * spb, chhing(True), 0.05)
    write("night_evening_by_the_lotus_pond", mix, 0.12)


def wind_paddy():
    """'Wind over the Paddy' - khloy flute, low roneat, light percussion. A pentatonic, 80 bpm."""
    spb = 60 / 80
    mel = ("A4:1 B4:1 D5:2 | E5:1 D5:.5 B4:.5 A4:2 | G4:1 A4:1 B4:1 D5:1 | B4:2 A4:2 |"
           "D5:1 E5:1 G5:1.5 E5:.5 | D5:2 B4:2 | A4:.5 B4:.5 D5:1 B4:1 G4:1 | A4:4 |"
           "E5:2 D5:1 E5:1 | G5:2 E5:2 | D5:1 B4:1 A4:1 B4:1 | D5:4 |"
           "B4:1 A4:1 G4:1 E4:1 | G4:1.5 A4:.5 B4:2 | A4:.5 G4:.5 E4:1 G4:1 B4:1 | A4:4")
    notes, beats = parse(mel)
    intro = 2
    mix = Mix((intro * 4 + beats) * spb + 3)
    start = intro * 4 * spb
    roots = ["A2", "A2", "G2", "A2", "D3", "G2", "E2", "A2", "E2", "G2", "D3", "D3", "G2", "E2", "E2", "A2"]
    for bar, r in enumerate(["A2", "A2"] + roots):
        for b in (0, 2):
            mix.add(bar * 4 * spb + b * spb, roneat(freq(r) * (1 if b == 0 else 1.5)), 0.22)
    for beat, name, d in notes:
        mix.add(start + beat * spb, khloy(freq(name), d * spb * 0.92), 0.24)
    play_percussion(mix, 16, spb, start, skor_beats=(0,), chhing_beats=(1, 3), gain=0.7, damped=True)
    write("day_wind_over_the_paddy", mix)


def boats_on_the_river():
    """'Boats on the River' - for festival days: a quick roneat tune over a driving skor
    beat, chhing on the off-beats and khloy joining in. D pentatonic, 120 bpm."""
    spb = 60 / 120
    a = ("D5:.5 E5:.5 F#5:.5 A5:.5 F#5:1 E5:1 | D5:.5 E5:.5 D5:.5 B4:.5 A4:2 | B4:.5 D5:.5 E5:.5 F#5:.5 A5:1 F#5:1 | E5:2 D5:2 |"
         "A5:1 B5:.5 A5:.5 F#5:1 E5:1 | D5:.5 E5:.5 F#5:1 E5:2 | D5:.5 B4:.5 A4:.5 B4:.5 D5:1 E5:1 | D5:4")
    b = ("F#5:1 A5:1 B5:2 | A5:.5 F#5:.5 E5:1 D5:2 | E5:1 F#5:.5 E5:.5 D5:1 B4:1 | A4:4 |"
         "B4:.5 D5:.5 E5:1 F#5:.5 E5:.5 D5:1 | E5:1 F#5:1 A5:2 | F#5:.5 E5:.5 D5:.5 B4:.5 D5:1 E5:1 | D5:4")
    roots_a = ["D2", "D2", "G2", "A2", "D2", "G2", "A2", "D2"]
    roots_b = ["D2", "G2", "A2", "A2", "G2", "D2", "A2", "D2"]
    intro = 2
    mix = Mix((intro + 32) * 4 * spb + 3)
    start = intro * 4 * spb
    play_percussion(mix, 2, spb, 0, skor_beats=(0, 1, 2, 3), chhing_beats=(), gain=0.9)   # the drum calls the boats
    for k, sec in enumerate((a, b, a, b)):
        mel, _ = parse(sec)
        play_roneat(mix, mel, spb, start + k * 32 * spb, 0.3)
        if sec is b:
            for beat, name, d in mel:
                mix.add(start + k * 32 * spb + beat * spb, khloy(freq(name) / 2, d * spb * 0.9), 0.16)
    play_khim_pattern(mix, (roots_a + roots_b) * 2, spb, start, 0.12)
    play_percussion(mix, 32, spb, start, skor_beats=(0, 1, 2, 3), chhing_beats=(1, 3), gain=0.85)
    write("festival_boats_on_the_river", mix)


def fireflies():
    """'Fireflies over the Paddy' - slow khim ripples and a khloy melody. A minor pentatonic, 60 bpm."""
    spb = 60 / 60
    mel = ("A4:2 C5:1 D5:1 | E5:3 D5:1 | C5:1 D5:.5 C5:.5 A4:2 | G4:2 A4:2 |"
           "C5:1.5 D5:.5 E5:1 G5:1 | A5:2 G5:1 E5:1 | D5:1 E5:.5 D5:.5 C5:1 D5:1 | E5:4 |"
           "G5:2 A5:1 G5:1 | E5:1.5 D5:.5 C5:2 | D5:1 C5:1 A4:1 C5:1 | D5:4 |"
           "E5:1 D5:1 C5:1 A4:1 | G4:2 A4:2 | C5:1 D5:.5 C5:.5 A4:1 G4:1 | A4:4")
    notes, beats = parse(mel)
    intro = 2
    mix = Mix((intro * 4 + beats) * spb + 4)
    start = intro * 4 * spb
    roots = ["A2", "A2", "A2", "G2", "C3", "A2", "G2", "A2", "C3", "A2", "G2", "G2", "A2", "G2", "G2", "A2"]
    play_khim_pattern(mix, ["A2", "A2"] + roots, spb, 0, 0.13, (0, 7, 12, 15, 19, 15, 12, 7))
    for beat, name, d in notes:
        mix.add(start + beat * spb, khloy(freq(name), d * spb * 0.92), 0.22)
    for bar in range(0, 16, 2):
        mix.add(start + bar * 4 * spb, chhing(True), 0.04)
    write("night_fireflies_over_the_paddy", mix, 0.11)


def monsoon_rain():
    """'Monsoon Afternoon' - for rain: soft khim ripples, a tro fiddle singing over them and
    high roneat drops falling like rain on the leaves. D minor pentatonic, 72 bpm."""
    spb = 60 / 72
    mel = ("A4:2 C5:1 A4:1 | G4:3 F4:1 | D4:1 F4:1 G4:1 A4:1 | G4:4 |"
           "A4:1.5 C5:.5 D5:2 | C5:1 A4:1 G4:2 | F4:1 G4:.5 F4:.5 D4:1 F4:1 | G4:4 |"
           "D5:2 C5:1 A4:1 | C5:1.5 A4:.5 G4:2 | A4:1 G4:1 F4:1 G4:1 | A4:4 |"
           "G4:1 F4:1 D4:1 F4:1 | G4:2 A4:2 | C5:1 A4:.5 G4:.5 F4:1 G4:1 | D4:4")
    notes, beats = parse(mel)
    intro = 2
    mix = Mix((intro * 4 + beats) * spb + 4)
    start = intro * 4 * spb
    roots = ["D2", "G2", "D2", "G2", "D2", "F2", "C3", "G2", "D2", "F2", "G2", "A2", "G2", "D2", "F2", "D2"]
    pattern = (0, 7, 12, 19, 24, 19, 12, 7)
    play_khim_pattern(mix, ["D2", "D2"] + roots, spb, 0, 0.12, pattern)
    prev = None
    for beat, name, d in notes:
        f = freq(name)
        mix.add(start + beat * spb, tro(f, d * spb * 0.95, prev), 0.24)
        prev = f
    drops = random.Random(31)
    t = 0.5
    while t < (intro * 4 + beats) * spb:   # raindrops: high, quiet, here and there
        mix.add(t, roneat(freq(drops.choice(("D6", "F6", "G6", "A6", "C6"))), 0.6), 0.05)
        t += drops.uniform(0.4, 1.6)
    write("rain_monsoon_afternoon", mix, 0.11)


def market_morning():
    """'Market Morning' - a bright day tune: roneat calling, khloy answering, skor and chhing.
    C pentatonic, 100 bpm."""
    spb = 60 / 100
    a = ("C5:.5 D5:.5 E5:1 G5:1 E5:1 | D5:.5 C5:.5 A4:1 G4:2 | A4:.5 C5:.5 D5:1 E5:.5 G5:.5 E5:1 | D5:4 |"
         "E5:1 G5:.5 A5:.5 G5:1 E5:1 | D5:.5 E5:.5 C5:1 A4:2 | G4:.5 A4:.5 C5:1 D5:1 E5:1 | C5:4")
    b = ("G5:1 A5:1 G5:.5 E5:.5 D5:1 | E5:1.5 D5:.5 C5:2 | A4:1 C5:.5 D5:.5 E5:1 D5:1 | C5:2 A4:2 |"
         "G4:1 A4:1 C5:1 D5:1 | E5:.5 G5:.5 E5:.5 D5:.5 C5:2 | D5:1 E5:.5 D5:.5 C5:1 A4:1 | C5:4")
    roots_a = ["C2", "A2", "C2", "G2", "C2", "A2", "G2", "C2"]
    roots_b = ["G2", "C2", "A2", "A2", "G2", "C2", "G2", "C2"]
    intro = 2
    mix = Mix((intro + 24) * 4 * spb + 3)
    start = intro * 4 * spb
    play_khim_pattern(mix, ["C2", "G2"], spb, 0, 0.13)
    for k, sec in enumerate((a, b, a)):
        mel, _ = parse(sec)
        play_roneat(mix, mel, spb, start + k * 32 * spb, 0.28)
        if sec is b:   # the flute answers an octave below
            for beat, name, d in mel:
                mix.add(start + k * 32 * spb + beat * spb + 0.5 * spb, khloy(freq(name) / 2, d * spb * 0.85), 0.14)
    play_khim_pattern(mix, roots_a + roots_b + roots_a, spb, start, 0.12)
    play_percussion(mix, 24, spb, start, skor_beats=(0, 2), chhing_beats=(1, 3), gain=0.8)
    write("day_market_morning", mix)


def moon_over_the_lake():
    """'Moon over the Lake' - a quiet night: khloy, then the tro, over slow khim.
    G minor pentatonic, 58 bpm."""
    spb = 60 / 58
    mel = ("G4:2 A#4:1 C5:1 | D5:3 C5:1 | A#4:1 C5:.5 A#4:.5 G4:2 | F4:2 G4:2 |"
           "A#4:1.5 C5:.5 D5:1 F5:1 | G5:2 F5:1 D5:1 | C5:1 D5:.5 C5:.5 A#4:1 C5:1 | D5:4 |"
           "F5:2 G5:1 F5:1 | D5:1.5 C5:.5 A#4:2 | C5:1 A#4:1 G4:1 A#4:1 | C5:4 |"
           "D5:1 C5:1 A#4:1 G4:1 | F4:2 G4:2 | A#4:1 C5:.5 A#4:.5 G4:1 F4:1 | G4:4")
    notes, beats = parse(mel)
    intro = 2
    mix = Mix((intro * 4 + beats) * spb + 4)
    start = intro * 4 * spb
    roots = ["G2", "G2", "G2", "F2", "A#2", "G2", "F2", "G2", "A#2", "G2", "F2", "F2", "G2", "F2", "F2", "G2"]
    play_khim_pattern(mix, ["G2", "G2"] + roots, spb, 0, 0.12, (0, 7, 12, 15, 19, 15, 12, 7))
    prev = None
    for beat, name, d in notes:
        f = freq(name)
        if beat < 32:
            mix.add(start + beat * spb, khloy(f, d * spb * 0.92), 0.22)
        else:
            mix.add(start + beat * spb, tro(f, d * spb * 0.95, prev), 0.22)
        prev = f
    for bar in range(0, 16, 2):
        mix.add(start + bar * 4 * spb, chhing(True), 0.04)
    write("night_moon_over_the_lake", mix, 0.11)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    morning()
    lotus_evening()
    wind_paddy()
    # added later; kept last so the pieces above come out the same
    boats_on_the_river()
    fireflies()
    monsoon_rain()
    market_morning()
    moon_over_the_lake()
