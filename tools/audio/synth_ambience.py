"""Synthesises the looping soundscapes of the open world's areas (own work, CC0). No samples are used.
Output: assets/audio/ambience/<id>_cc0.wav (22.05 kHz mono, seamless loop). Run: python tools/audio/synth_ambience.py [id ...]"""
import os, sys, wave
import numpy as np

SR = 22050
DUR = 24.0       # loop length
XF = 2.0         # tail crossfaded into the head
N = int((DUR + XF) * SR)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "ambience")


def noise(rng, lo, hi, n=N):
    f = np.fft.rfft(rng.standard_normal(n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    w = np.clip((fr - lo * 0.7) / (lo * 0.3 + 1e-9), 0, 1) * np.clip((hi * 1.3 - fr) / (hi * 0.3 + 1e-9), 0, 1)
    x = np.fft.irfft(f * w, n)
    return x / (np.abs(x).std() * 3 + 1e-9)


def swell(rng, rate, depth, n=N):
    """Slow random loudness between 1-depth and 1."""
    k = max(int(n / SR * rate) + 3, 4)
    pts = rng.random(k)
    x = np.linspace(0, k - 1.001, n)
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return 1 - depth + depth * (pts[i] * (1 - f) + pts[i + 1] * f)


def env(n, att, rel):
    e = np.ones(n)
    a = min(max(int(att * SR), 1), n)
    r = min(max(int(rel * SR), 1), n)
    e[:a] *= np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r) ** 2
    return e


def put(buf, sound, at, gain):
    i = int(at * SR) % len(buf)
    end = min(i + len(sound), len(buf))
    buf[i:end] += sound[: end - i] * gain


def sweep(f0, f1, dur, harm=0.0, vib=0.0, vib_hz=30.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.linspace(f0, f1, n) * (1 + vib * np.sin(2 * np.pi * vib_hz * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + harm * np.sin(2 * ph)) * env(n, dur * 0.15, dur * 0.5)


# --- layers ------------------------------------------------------------------------------

def wind(rng, buf, gain, lo=90, hi=700, gust=0.7, rate=0.18, howl=0.0):
    buf += noise(rng, lo, hi) * swell(rng, rate, gust) * gain
    if howl > 0:
        for f in (310, 430, 570):
            buf += noise(rng, f, f * 1.06) * swell(rng, 0.25, 1.0) ** 3 * gain * howl


def leaves(rng, buf, gain, rate=0.35):
    buf += noise(rng, 2200, 6500) * swell(rng, rate, 0.9) ** 2 * gain


def birds(rng, buf, gain, phrases, lo=2400, hi=4800):
    for _ in range(phrases):
        at = rng.uniform(0, DUR)
        base = rng.uniform(lo, hi)
        loud = gain * rng.uniform(0.35, 1.0)
        kind = rng.integers(0, 3)
        t = at
        for k in range(int(rng.integers(2, 7))):
            if kind == 0:
                s = sweep(base * 1.25, base * 0.9, rng.uniform(0.05, 0.09))
            elif kind == 1:
                s = sweep(base * 0.9, base * 1.2, rng.uniform(0.08, 0.14), vib=0.04)
            else:
                s = sweep(base, base * (1.1 if k % 2 else 0.85), 0.07, harm=0.15)
            put(buf, s, t, loud)
            t += len(s) / SR + rng.uniform(0.02, 0.09)


def call(rng, buf, gain, count, f0, f1, dur, harm=0.6, rough=0.25, reps=(1, 3), gap=0.18):
    """A crow, raven, gull or owl: a voiced sweep with a little breath on it."""
    for _ in range(count):
        t = rng.uniform(0, DUR)
        for _k in range(int(rng.integers(reps[0], reps[1] + 1))):
            s = sweep(f0 * rng.uniform(0.94, 1.06), f1 * rng.uniform(0.94, 1.06), dur, harm=harm)
            s = s * (1 - rough + rough * np.abs(noise(rng, 30, 90, len(s))))
            put(buf, s, t, gain)
            t += dur + gap


def crickets(rng, buf, gain, voices=3):
    t = np.arange(N) / SR
    for _ in range(voices):
        f = rng.uniform(3800, 5200)
        pulse = (np.sin(2 * np.pi * rng.uniform(26, 38) * t) > 0.2).astype(float)
        song = (np.sin(2 * np.pi * rng.uniform(1.1, 2.2) * t + rng.uniform(0, 6)) > -0.1).astype(float)
        k = np.ones(120) / 120
        gate = np.convolve(pulse * song, k, mode="same")
        buf += np.sin(2 * np.pi * f * t) * gate * swell(rng, 0.15, 0.6) * gain * rng.uniform(0.5, 1.0)


def frogs(rng, buf, gain, count):
    for _ in range(count):
        at = rng.uniform(0, DUR)
        f = rng.uniform(180, 620)
        loud = gain * rng.uniform(0.25, 1.0)
        for k in range(int(rng.integers(1, 5))):
            n = int(rng.uniform(0.08, 0.2) * SR)
            t = np.arange(n) / SR
            s = np.sin(2 * np.pi * f * t + 2.5 * np.sin(2 * np.pi * f * 0.5 * t))
            s *= (0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(35, 60) * t)) * env(n, 0.01, 0.07)
            put(buf, s, at + k * 0.26, loud)


def drips(rng, buf, gain, count):
    for _ in range(count):
        f = rng.uniform(700, 1500)
        put(buf, sweep(f, f * 1.8, rng.uniform(0.03, 0.07)), rng.uniform(0, DUR), gain * rng.uniform(0.3, 1.0))


def creaks(rng, buf, gain, count, f_lo=120, f_hi=300):
    for _ in range(count):
        dur = rng.uniform(0.5, 1.4)
        n = int(dur * SR)
        t = np.arange(n) / SR
        f = rng.uniform(f_lo, f_hi)
        rate = np.linspace(rng.uniform(14, 30), rng.uniform(40, 70), n)
        teeth = (np.sin(2 * np.pi * np.cumsum(rate) / SR) > 0.93).astype(float)
        ring = np.exp(-np.arange(600) / 90.0) * np.sin(2 * np.pi * f * 3 * np.arange(600) / SR)
        s = np.convolve(teeth, ring, mode="same") * env(n, 0.1, 0.3)
        put(buf, s / (np.abs(s).max() + 1e-9), rng.uniform(0, DUR), gain * rng.uniform(0.4, 1.0))


def surf(rng, buf, gain):
    t = np.arange(N) / SR
    low = noise(rng, 60, 500)
    foam = noise(rng, 900, 5000)
    period = DUR / 3.0
    for shift, loud in ((0.0, 1.0), (period * 0.55, 0.55)):
        ph = ((t + shift) % period) / period
        rise = np.clip(ph / 0.45, 0, 1) ** 2 * np.clip((1 - ph) / 0.55, 0, 1) ** 1.2
        crash = np.exp(-((ph - 0.5) / 0.14) ** 2)
        buf += (low * (0.25 + rise) + foam * crash * 0.55) * gain * loud


def lapping(rng, buf, gain, count):
    for _ in range(count):
        dur = rng.uniform(0.25, 0.7)
        n = int(dur * SR)
        s = noise(rng, rng.uniform(250, 500), rng.uniform(900, 1800), n) * env(n, dur * 0.45, dur * 0.5)
        put(buf, s, rng.uniform(0, DUR), gain * rng.uniform(0.2, 1.0))


def drums(rng, buf, gain, bpm=72):
    beat = 60.0 / bpm
    pattern = [(0.0, 1.0), (0.75, 0.5), (1.0, 0.75), (2.0, 1.0), (2.5, 0.45), (3.0, 0.7)]
    bar = beat * 4
    t0 = 0.0
    while t0 < DUR - 0.1:
        for off, loud in pattern:
            n = int(0.45 * SR)
            t = np.arange(n) / SR
            s = np.sin(2 * np.pi * np.cumsum(88 - 40 * np.minimum(t / 0.2, 1)) / SR) * np.exp(-t / 0.13)
            s += noise(rng, 150, 900, n) * np.exp(-t / 0.02) * 0.3
            put(buf, s, t0 + off * beat, gain * loud * rng.uniform(0.85, 1.0))
        t0 += bar


def fire(rng, buf, gain):
    buf += noise(rng, 90, 500) * swell(rng, 3.0, 0.5) * gain * 0.5
    for _ in range(int(DUR * 9)):
        n = int(rng.uniform(0.002, 0.012) * SR)
        put(buf, noise(rng, 1500, 6000, max(n, 64)) * env(max(n, 64), 0.001, 0.008), rng.uniform(0, DUR), gain * rng.uniform(0.1, 1.0))


def murmur(rng, buf, gain):
    """A crowd heard from far off: formant bands that rise and fall like speech."""
    for f in (260, 420, 640, 900, 1250):
        buf += noise(rng, f * 0.85, f * 1.15) * swell(rng, rng.uniform(2.5, 4.5), 0.85) * swell(rng, 0.2, 0.5) * gain


def bell(rng, buf, gain, strikes, f=415.0):
    for k in range(strikes):
        n = int(3.0 * SR)
        t = np.arange(n) / SR
        s = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / d) for m, a, d in ((1, 1.0, 1.4), (2.0, 0.5, 0.9), (2.4, 0.35, 0.7), (3.0, 0.2, 0.4)))
        put(buf, s * env(n, 0.004, 0.5), 3.0 + k * 2.1, gain)


def skitter(rng, buf, gain, bursts):
    for _ in range(bursts):
        t = rng.uniform(0, DUR)
        for _k in range(int(rng.integers(6, 22))):
            n = int(0.012 * SR)
            put(buf, noise(rng, 1800, 5200, n) * env(n, 0.001, 0.009), t, gain * rng.uniform(0.2, 1.0))
            t += rng.uniform(0.025, 0.07)


def buzz(rng, buf, gain, count):
    for _ in range(count):
        dur = rng.uniform(1.5, 4.0)
        n = int(dur * SR)
        t = np.arange(n) / SR
        f = rng.uniform(150, 260) * (1 + 0.06 * np.sin(2 * np.pi * rng.uniform(1.5, 4) * t))
        ph = 2 * np.pi * np.cumsum(f) / SR
        s = sum(np.sin(ph * k) / k for k in (1, 2, 3, 5)) * np.sin(np.pi * t / dur) ** 2
        put(buf, s, rng.uniform(0, DUR), gain * rng.uniform(0.4, 1.0))


def drone(rng, buf, gain, f=43.0):
    t = np.arange(N) / SR
    for m, a in ((1.0, 1.0), (1.503, 0.5), (2.01, 0.35), (2.98, 0.15)):
        buf += np.sin(2 * np.pi * f * m * t) * swell(rng, 0.12, 0.7) * gain * a


def breath(rng, buf, gain):
    """Something very large breathing far below: slow out-breaths of low noise."""
    t = np.arange(N) / SR
    period = DUR / 3.0
    ph = (t % period) / period
    shape = np.clip(np.sin(np.pi * ph / 0.6), 0, 1) ** 2 * (ph < 0.6)
    buf += noise(rng, 45, 260) * shape * gain


# --- the soundscapes ------------------------------------------------------------------------

def meadow(r, b):
    wind(r, b, 0.10, gust=0.7)
    birds(r, b, 0.16, 16)


def fields(r, b):
    wind(r, b, 0.09, 120, 900)
    birds(r, b, 0.13, 20, 3000, 5600)
    leaves(r, b, 0.035)


def birchwood(r, b):
    wind(r, b, 0.07)
    leaves(r, b, 0.075)
    birds(r, b, 0.17, 24, 2200, 4600)


def deepwood(r, b):
    wind(r, b, 0.09, 60, 320, rate=0.1)
    leaves(r, b, 0.05, 0.15)
    birds(r, b, 0.09, 7, 1500, 2800)
    creaks(r, b, 0.14, 4, 90, 180)
    call(r, b, 0.07, 3, 520, 430, 0.5, harm=0.2, reps=(2, 3), gap=0.25)


def camp(r, b):
    wind(r, b, 0.05)
    drums(r, b, 0.30)
    fire(r, b, 0.16)


def mere(r, b):
    wind(r, b, 0.05)
    lapping(r, b, 0.14, 55)
    birds(r, b, 0.08, 6)
    call(r, b, 0.08, 2, 820, 640, 0.7, harm=0.15, rough=0.1, reps=(2, 2), gap=0.1)


def moor(r, b):
    wind(r, b, 0.22, 80, 900, 0.8, 0.22, howl=0.16)
    call(r, b, 0.05, 2, 1900, 1400, 0.45, harm=0.1, reps=(2, 4))


def crags(r, b):
    wind(r, b, 0.18, 100, 1100, 0.85, 0.3, howl=0.22)
    call(r, b, 0.10, 3, 620, 480, 0.22, harm=0.8, rough=0.6, reps=(2, 4), gap=0.14)


def mine(r, b):
    wind(r, b, 0.11, 70, 450, howl=0.08)
    creaks(r, b, 0.22, 7)
    drips(r, b, 0.08, 14)


def hollows(r, b):
    wind(r, b, 0.13, 150, 1300, 0.8)
    skitter(r, b, 0.13, 9)
    buzz(r, b, 0.035, 6)


def city(r, b):
    wind(r, b, 0.04)
    murmur(r, b, 0.055)
    bell(r, b, 0.09, 3)
    call(r, b, 0.06, 4, 1500, 1050, 0.3, harm=0.5, rough=0.3, reps=(2, 5), gap=0.1)
    creaks(r, b, 0.05, 5)


def coast(r, b):
    surf(r, b, 0.17)
    wind(r, b, 0.08, 120, 900)
    call(r, b, 0.09, 6, 1600, 1100, 0.32, harm=0.5, rough=0.25, reps=(2, 5), gap=0.09)


def fen(r, b):
    wind(r, b, 0.05, 80, 300)
    frogs(r, b, 0.14, 30)
    drips(r, b, 0.07, 26)
    buzz(r, b, 0.025, 5)
    lapping(r, b, 0.05, 18)


def pinewood(r, b):
    wind(r, b, 0.15, 200, 1600, 0.75, 0.2)
    creaks(r, b, 0.08, 3)
    call(r, b, 0.09, 3, 460, 340, 0.2, harm=0.9, rough=0.7, reps=(2, 3), gap=0.16)
    birds(r, b, 0.06, 5)


def peaks(r, b):
    wind(r, b, 0.24, 200, 1800, 0.8, 0.3, howl=0.2)


def abyss(r, b):
    drone(r, b, 0.12)
    breath(r, b, 0.28)
    wind(r, b, 0.05, 60, 250)
    drips(r, b, 0.04, 6)


def night_field(r, b):
    wind(r, b, 0.06, gust=0.6)
    crickets(r, b, 0.05, 4)
    call(r, b, 0.09, 3, 390, 340, 0.42, harm=0.15, rough=0.1, reps=(2, 3), gap=0.22)


def night_woods(r, b):
    wind(r, b, 0.08, 60, 350, rate=0.1)
    crickets(r, b, 0.03, 3)
    call(r, b, 0.14, 4, 360, 300, 0.5, harm=0.15, rough=0.1, reps=(1, 4), gap=0.2)
    creaks(r, b, 0.10, 4, 90, 180)


def night_wind(r, b):
    wind(r, b, 0.19, 80, 900, 0.85, 0.2, howl=0.2)
    call(r, b, 0.07, 2, 520, 680, 1.8, harm=0.35, rough=0.15, reps=(1, 1))


def night_water(r, b):
    wind(r, b, 0.04)
    lapping(r, b, 0.11, 40)
    frogs(r, b, 0.07, 14)
    crickets(r, b, 0.03, 2)


def night_fen(r, b):
    wind(r, b, 0.05, 60, 250)
    frogs(r, b, 0.17, 46)
    crickets(r, b, 0.035, 3)
    drips(r, b, 0.06, 20)
    call(r, b, 0.05, 3, 700, 420, 1.2, harm=0.2, rough=0.1, reps=(1, 1))


def night_city(r, b):
    wind(r, b, 0.05)
    crickets(r, b, 0.025, 2)
    murmur(r, b, 0.014)
    bell(r, b, 0.07, 1, 311.0)
    creaks(r, b, 0.05, 3)


SOUNDS = [meadow, fields, birchwood, deepwood, camp, mere, moor, crags, mine, hollows, city, coast, fen, pinewood, peaks, abyss,
          night_field, night_woods, night_wind, night_water, night_fen, night_city]


def render(fn):
    rng = np.random.default_rng(sum(map(ord, fn.__name__)) * 7919)
    buf = np.zeros(N)
    fn(rng, buf)
    n = int(DUR * SR)
    k = N - n
    t = np.linspace(0, 1, k)
    loop = buf[:n].copy()
    loop[:k] = loop[:k] * np.sqrt(t) + buf[n:] * np.sqrt(1 - t)
    rms = np.sqrt(np.mean(loop ** 2)) + 1e-9
    loop *= 10 ** (-24 / 20) / rms
    peak = np.abs(loop).max()
    if peak > 0.8:
        loop = np.tanh(loop / 0.8) * 0.8
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, fn.__name__ + "_cc0.wav")
    w = wave.open(path, "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(loop, -1, 1) * 32767).astype(np.int16).tobytes())
    w.close()
    print(fn.__name__, "peak %.2f" % np.abs(loop).max())


if __name__ == "__main__":
    for fn in SOUNDS:
        if len(sys.argv) == 1 or fn.__name__ in sys.argv[1:]:
            render(fn)
