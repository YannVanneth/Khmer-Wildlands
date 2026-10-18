"""Sound effects and ambience loops, synthesised from scratch (standard library only):

    python3 tools/audio/build_sfx.py

Writes audio/sfx/*.wav. These are synthesised imitations, not field recordings;
replace any file with a real recording of the same name (keep it short and quiet).
"""
import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "audio", "sfx")
rnd = random.Random(7)


def buf(seconds):
    return [0.0] * int(seconds * RATE)


def noise():
    return rnd.random() * 2 - 1


class Filter:
    """One-pole low-pass; high-pass = input - lowpass."""
    def __init__(self, cutoff):
        self.a = math.exp(-math.tau * cutoff / RATE)
        self.y = 0.0

    def lp(self, x):
        self.y = (1 - self.a) * x + self.a * self.y
        return self.y

    def hp(self, x):
        return x - self.lp(x)


def add(b, start, samples, gain=1.0):
    i0 = int(start * RATE)
    for i, s in enumerate(samples):
        if 0 <= i0 + i < len(b):
            b[i0 + i] += s * gain


def thunk(freq=170.0, length=0.16, click=0.5):
    """Wooden knock: falling low tone + short filtered click."""
    out, ph, f = [], 0.0, Filter(2500)
    for i in range(int(length * RATE)):
        t = i / RATE
        ph += math.tau * freq * (1 + 0.6 * math.exp(-t * 40)) / RATE
        out.append(math.sin(ph) * math.exp(-t * 28) + click * f.lp(noise()) * math.exp(-t * 120))
    return out


def rustle(length=0.18, bright=3000, bumps=4):
    out, f = [], Filter(bright)
    for i in range(int(length * RATE)):
        t = i / RATE
        env = math.sin(math.pi * t / length) * (0.6 + 0.4 * math.sin(math.tau * bumps * t / length) ** 2)
        out.append(f.hp(noise()) * env * 0.8)
    return out


def ping(freq, length=0.35, partials=((1, 1), (2.76, 0.4), (5.4, 0.2)), decay=9):
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        out.append(sum(a * math.sin(math.tau * freq * p * t) for p, a in partials) * math.exp(-t * decay) / 1.6)
    return out


def sweep(f0, f1, length, wave_="sin", decay=6.0):
    out, ph = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        f = f0 + (f1 - f0) * (t / length)
        ph += math.tau * f / RATE
        s = math.sin(ph) if wave_ == "sin" else 2 * ((ph / math.tau) % 1.0) - 1
        out.append(s * math.exp(-t * decay))
    return out


def splash(length=0.45):
    out, lpf = [], Filter(1800)
    for i in range(int(length * RATE)):
        t = i / RATE
        out.append(lpf.lp(noise()) * math.exp(-t * 9) * 1.6)
    for k in range(4):   # bubbles
        add(out, 0.05 + k * 0.07 + rnd.random() * 0.03, sweep(350 + rnd.random() * 250, 900, 0.06, decay=25), 0.35)
    return out


def chirp(base):
    """A small bird call: 2-4 quick rising/falling whistles."""
    out = []
    for k in range(rnd.randint(2, 4)):
        f0 = base * (1 + rnd.random() * 0.3)
        seg = sweep(f0, f0 * rnd.choice((1.4, 0.75)), 0.07, decay=14)
        out += seg + [0.0] * int(0.04 * RATE)
    return out


def rooster():
    """Cartoon cock-a-doodle-doo: bright buzzy glides through four syllables."""
    out, ph, f = [], 0.0, Filter(2200)
    segs = [(520, 600, 0.11), (600, 640, 0.11), (640, 820, 0.16), (820, 520, 0.55)]
    for f0, f1, d in segs:
        for i in range(int(d * RATE)):
            t = i / RATE
            fr = (f0 + (f1 - f0) * t / d) * (1 + 0.02 * math.sin(math.tau * 30 * t))
            ph += math.tau * fr / RATE
            saw = 2 * ((ph / math.tau) % 1.0) - 1
            env = min(1.0, t / 0.02) * min(1.0, (d - t) / 0.04)
            out.append(f.lp(saw) * env * 1.4)
        out += [0.0] * int(0.03 * RATE)
    return out


def cluck():
    out = []
    for k in range(3):
        out += sweep(420, 300, 0.05, "saw", 30) + [0.0] * int(0.08 * RATE)
    return out


def grunt():
    out, ph, f = [], 0.0, Filter(700)
    for i in range(int(0.45 * RATE)):
        t = i / RATE
        ph += math.tau * (95 - 30 * t) / RATE
        saw = 2 * ((ph / math.tau) % 1.0) - 1
        am = 0.5 + 0.5 * math.sin(math.tau * 22 * t)
        out.append(f.lp(saw * am + 0.3 * noise()) * math.exp(-t * 3) * 2.0)
    return out


def woof():
    """Dog bark: a quick pitch-dropping buzzy tone with breathy noise, twice."""
    out = []
    for k in range(2):
        ph, f = 0.0, Filter(1400)
        for i in range(int(0.13 * RATE)):
            t = i / RATE
            fr = 520 - 1800 * t
            ph += math.tau * fr / RATE
            saw = 2 * ((ph / math.tau) % 1.0) - 1
            env = min(1.0, t / 0.008) * math.exp(-t * 18)
            out.append(f.lp(saw * 0.8 + noise() * 0.5) * env * 1.8)
        out += [0.0] * int(0.09 * RATE)
    return out


def loop_bed(seconds, fill):
    """Builds a seamless loop: renders extra, then cross-fades the tail into the head."""
    over = 1.0
    b = buf(seconds + over)
    fill(b, seconds + over)
    n, m = int(seconds * RATE), int(over * RATE)
    for i in range(m):
        w = i / m
        b[i] = b[i] * w + b[n + i] * (1 - w)
    return b[:n]


def wind(b, total, level=0.12):
    f1, f2 = Filter(400), Filter(400)
    for i in range(len(b)):
        t = i / RATE
        swell = 0.6 + 0.4 * math.sin(math.tau * t / 7.3) * math.sin(math.tau * t / 3.1 + 1)
        b[i] += f2.lp(f1.lp(noise())) * level * swell * 6


def day_ambience(b, total):
    wind(b, total, 0.08)
    t = 0.5
    while t < total - 1:
        add(b, t, chirp(rnd.choice((2600, 3200, 3800))), 0.18)
        t += rnd.uniform(1.2, 4.0)
    for t in (5.0, 19.0):
        add(b, t, cluck(), 0.12)


def night_ambience(b, total):
    wind(b, total, 0.05)
    for c in range(4):   # crickets: pulsed high tones in short trains
        freq = 4200 + c * 230
        period = 0.55 + c * 0.13
        t = rnd.random()
        while t < total - 0.5:
            for p in range(6):
                start = t + p * 0.035
                add(b, start, [math.sin(math.tau * freq * i / RATE) * math.sin(math.pi * i / (0.02 * RATE))
                               for i in range(int(0.02 * RATE))], 0.035)
            t += period
    t = 1.0
    while t < total - 1:   # frogs
        for k in range(2):
            add(b, t + k * 0.12, sweep(260, 180, 0.08, "saw", 20), 0.12)
        t += rnd.uniform(2.0, 5.0)


def rain(b, total):
    f = Filter(2500)
    for i in range(len(b)):
        b[i] += f.lp(noise()) * 0.25
    for k in range(int(total * 30)):   # drops on leaves
        add(b, rnd.uniform(0, total), [noise() * math.exp(-j / 40) for j in range(200)], 0.25)


def thunder(length=2.8):
    """A crack, then a long low rumble rolling away."""
    b = buf(length)
    lp1, lp2 = Filter(160), Filter(160)
    for i in range(len(b)):
        t = i / RATE
        env = min(1.0, t / 0.05) * math.exp(-t * 1.3) * (0.7 + 0.3 * math.sin(t * 9.0) * math.sin(t * 3.3))
        b[i] = lp2.lp(lp1.lp(noise())) * env * 7.0
    hp = Filter(1800)
    for i in range(int(0.12 * RATE)):
        b[i] += hp.hp(noise()) * math.exp(-i / 900) * 0.6
    return b


def whoosh(length=0.42, f0=900, f1=2600):
    """A rod swishing through the air (band-passed noise sweeping up)."""
    out, lo, hi = [], Filter(f0), Filter(f0)
    n = int(length * RATE)
    for i in range(n):
        k = i / n
        lo.a = math.exp(-math.tau * (f0 + (f1 - f0) * k) / RATE)
        x = lo.lp(noise()) - hi.lp(noise()) * 0.3
        out.append(x * math.sin(math.pi * k) * 1.4)
    return out


def plop():
    out = sweep(520, 240, 0.16, "sin", 16)
    add(out, 0.0, [Filter(1500).lp(noise()) * math.exp(-j / 250) for j in range(int(0.08 * RATE))], 0.5)
    return out


def ratchet(clicks=7, gap=0.055):
    b = buf(clicks * gap + 0.05)
    for k in range(clicks):
        add(b, k * gap, [Filter(4000).hp(noise()) * math.exp(-j / 40) for j in range(int(0.012 * RATE))], 0.9)
    return b


def melody(notes, step=0.11, decay=8):
    b = buf(step * len(notes) + 0.45)
    for k, f in enumerate(notes):
        add(b, k * step, ping(f, 0.45, ((1, 1), (2.0, 0.25), (3.0, 0.1)), decay), 0.8)
    return b


def skor():
    """The skor drum that keeps the rowers' rhythm: a deep skin thump."""
    out = sweep(150, 70, 0.32, "sin", 9)
    add(out, 0.0, [Filter(700).lp(noise()) * math.exp(-j / 180) for j in range(int(0.05 * RATE))], 0.6)
    return out


def cicadas(b, total, freq=5200.0, level=0.05):
    """Cicadas in the canopy: a buzzing high drone that swells up and dies away."""
    swells = []
    t = rnd.uniform(0.0, 2.0)
    while t < total:
        swells.append((t, rnd.uniform(4.0, 7.0)))
        t += rnd.uniform(6.0, 10.0)
    for start, length in swells:
        i0, n = int(start * RATE), int(length * RATE)
        f = freq * rnd.uniform(0.9, 1.1)
        for i in range(n):
            if i0 + i >= len(b):
                break
            k = i / n
            env = min(1.0, k * 4.0) * min(1.0, (1.0 - k) * 2.5)
            pulse = (0.5 + 0.5 * math.sin(math.tau * 92.0 * i / RATE)) ** 4
            b[i0 + i] += math.sin(math.tau * f * i / RATE) * pulse * env * level


def whoop(f0, f1, length):
    """One gibbon note: a glide with a wobble, swelling and fading."""
    out, ph = [], 0.0
    n = int(length * RATE)
    for i in range(n):
        k = i / n
        f = f0 + (f1 - f0) * k + 25.0 * math.sin(math.tau * 9.0 * i / RATE)
        ph += math.tau * f / RATE
        out.append((math.sin(ph) + 0.25 * math.sin(2 * ph)) * math.sin(math.pi * k))
    return out


def gibbon():
    """A gibbon's great call in the distance: whoops rising higher and faster, then a fall."""
    out = buf(3.4)
    t, f, gap = 0.0, 520.0, 0.42
    for k in range(7):
        add(out, t, whoop(f, f * 1.45, 0.22 + 0.02 * (6 - k)), 1.0)
        t += gap
        f *= 1.08
        gap *= 0.86
    add(out, t + 0.05, whoop(f * 1.4, f * 0.7, 0.5), 0.9)
    lp = Filter(1800)   # far off through the trees
    return [lp.lp(x) for x in out]


def koel():
    """A koel calling: 'ko-el', rising, a few times."""
    out = buf(2.2)
    for k in range(3):
        add(out, k * 0.6, sweep(620 + k * 40, 900 + k * 60, 0.2, decay=4), 1.0)
        add(out, k * 0.6 + 0.24, sweep(900 + k * 60, 1150 + k * 70, 0.24, decay=4), 1.0)
    return out


def jungle_ambience(b, total):
    wind(b, total, 0.05)
    cicadas(b, total)
    cicadas(b, total, 6100.0, 0.03)
    t = 0.8
    while t < total - 1:
        add(b, t, chirp(rnd.choice((2200, 2900, 3500))), 0.12)
        t += rnd.uniform(1.5, 4.5)
    add(b, 4.0, gibbon(), 0.22)
    add(b, 15.5, koel(), 0.1)
    add(b, 21.0, gibbon(), 0.14)


def wingbeats(beats=5):
    """A hornbill flying over: big wings whooshing like a steam train, heard from below."""
    b = buf(beats * 0.32 + 0.4)
    for k in range(beats):
        add(b, k * 0.32, whoosh(0.26, 300, 900), 1.0 - k * 0.12)
    return b


def quack(n=2):
    """A duck's nasal quacks: a buzzy falling tone through a nasal band."""
    b = buf(n * 0.22 + 0.1)
    for k in range(n):
        out, ph, lp = [], 0.0, Filter(1600)
        for i in range(int(0.15 * RATE)):
            t = i / RATE
            f = 520 - t * 900
            ph += f / RATE
            saw = 2 * (ph % 1.0) - 1
            out.append(lp.lp(saw) * math.sin(math.pi * t / 0.15) * (1 + 0.3 * math.sin(math.tau * 35 * t)))
        add(b, k * 0.2 + rnd.uniform(0, 0.03), out, 1.0 - k * 0.15)
    return b


def write(name, b, peak=0.7):
    m = max(1e-6, max(abs(x) for x in b))
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(math.tanh(x / m * peak * 1.2) * 30000)) for x in b))
    print(path)


def main():
    os.makedirs(OUT, exist_ok=True)
    write("chop", thunk(160, 0.2, 0.9))
    write("pick", rustle(0.16, 2500, 3), 0.5)
    write("water", splash())
    h = rustle(0.2, 2000, 2)
    add(h, 0.08, ping(1568, 0.4), 0.35)
    add(h, 0.16, ping(2349, 0.4), 0.3)
    write("harvest", h, 0.55)
    c = ping(2400, 0.25, ((1, 1), (2.4, 0.5), (3.9, 0.3)), 14)
    add(c, 0.09, ping(3000, 0.3, ((1, 1), (2.4, 0.5), (3.9, 0.3)), 12), 0.8)
    write("coin", c, 0.45)
    s = [noise() * math.exp(-i / 300) for i in range(int(0.05 * RATE))] + rustle(0.25, 1200, 1)
    write("scare", s, 0.6)
    write("boar", grunt(), 0.65)
    hurt = thunk(110, 0.25, 0.3)
    add(hurt, 0.05, sweep(420, 220, 0.25, "sin", 6), 0.4)
    write("hurt", hurt, 0.6)
    bld = buf(0.75)
    for k in range(3):
        add(bld, k * 0.22, thunk(200 + k * 15, 0.18, 1.0))
    write("build", bld, 0.6)
    eat = buf(0.4)
    for k in range(2):
        add(eat, k * 0.18, [Filter(3000).hp(noise()) * math.exp(-j / 500) for j in range(int(0.1 * RATE))], 0.7)
    write("eat", eat, 0.5)
    write("ui", ping(1200, 0.06, ((1, 1),), 60), 0.3)
    write("step", [Filter(900).lp(noise()) * math.exp(-i / 120) for i in range(int(0.06 * RATE))], 0.25)
    write("rooster", rooster(), 0.55)
    write("cluck", cluck(), 0.45)
    write("bark", woof(), 0.55)
    write("ambience_day", loop_bed(24.0, day_ambience), 0.35)
    write("ambience_night", loop_bed(24.0, night_ambience), 0.35)
    write("ambience_rain", loop_bed(12.0, rain), 0.4)
    # --- added with the weather, fishing and festival update (kept last, so the
    # sounds above come out identical when the script is run again)
    write("thunder", thunder(), 0.7)
    cast = whoosh()
    add(cast, 0.36, plop(), 0.5)
    write("cast", cast, 0.5)
    write("bite", plop(), 0.6)
    write("reel", ratchet(), 0.4)
    write("catch", melody([784, 988, 1175, 1568]), 0.5)        # pentatonic run up
    write("escape", melody([659, 523, 392], 0.13, 10), 0.4)
    gift = ping(1760, 0.5, ((1, 1), (2.76, 0.3)), 7)
    add(gift, 0.12, ping(2349, 0.5, ((1, 1), (2.76, 0.3)), 7), 0.7)
    write("gift", gift, 0.4)
    write("quest", melody([587, 659, 784, 988, 1175], 0.09), 0.5)
    write("drum", skor(), 0.75)
    write("flap", rustle(0.3, 1400, 5), 0.45)
    write("ambience_jungle", loop_bed(30.0, jungle_ambience), 0.35)
    write("wings", wingbeats(), 0.45)
    write("quack", quack(), 0.4)
    write("step_wood", thunk(240, 0.09, 0.4), 0.3)                       # hollow planks of a pier or bridge
    frog = buf(0.3)
    for k in range(2):
        add(frog, k * 0.12, sweep(300, 190, 0.08, "saw", 20), 1.0)
    write("frog", frog, 0.4)
    write("step_sand", [Filter(2400).lp(noise()) * math.exp(-i / 260) for i in range(int(0.07 * RATE))], 0.22)


if __name__ == "__main__":
    main()
