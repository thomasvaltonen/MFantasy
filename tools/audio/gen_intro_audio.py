"""Intron alkuosan äänet (rummut, laulu, kuiskaus, tuuli, veden alla, sydämenlyönti, kuplat, isku). Generoitu tässä skriptissä (CC0, ei ulkoisia näytteitä).
Käyttö: python tools/audio/gen_intro_audio.py -> assets/audio/intro/*.wav (44.1 kHz, 16 bit, mono)."""
import os
import wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "assets", "audio", "intro")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(25112026)


def save(name, x, peak=0.9):
    x = x / max(np.abs(x).max(), 1e-9) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, round(len(x) / SR, 2), "s")


def tt(d):
    return np.arange(int(SR * d)) / SR


def lp(x, f, order=4):
    return sosfilt(butter(order, f, "lp", fs=SR, output="sos"), x)


def hp(x, f, order=4):
    return sosfilt(butter(order, f, "hp", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=3):
    return sosfilt(butter(order, [lo, hi], "bp", fs=SR, output="sos"), x)


def noise(d):
    return rng.standard_normal(int(SR * d))


def drum(f0, d, tone=1.0, nz=0.25, decay=7.0):
    t = tt(d)
    f = f0 * (1 + 1.4 * np.exp(-t * 28))
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t * decay)
    skin = lp(noise(d), 900) * np.exp(-t * 30) * nz
    return (body * tone + skin) * (1 - np.exp(-t * 900))


# --- rummut ---
save("drum_low", drum(62, 0.9, 1.0, 0.3, 5.5))
save("drum_mid", drum(105, 0.6, 1.0, 0.45, 9.0))
save("drum_high", drum(170, 0.4, 0.9, 0.6, 14.0))

# --- sydämenlyönti (lub-dub) ---
t = tt(1.0)
beat = np.zeros_like(t)
for off, amp, f in ((0.0, 1.0, 52), (0.26, 0.7, 62)):
    n = int(off * SR)
    d = drum(f, 0.5, 1.0, 0.1, 10.0)
    beat[n:n + len(d)] += d[:len(beat) - n] * amp
save("heartbeat", lp(beat, 220))

# --- laulu: matala kuoro (formantit "o"/"u", vibrato), 14 s silmukaton pätkä ---
def voice(f0, d, vowel, vib=5.0, vibd=0.012, seed=0):
    r = np.random.default_rng(seed)
    t = tt(d)
    f = f0 * (1 + vibd * np.sin(2 * np.pi * vib * t + r.uniform(0, 6)) + 0.004 * lp(r.standard_normal(len(t)), 3))
    ph = 2 * np.pi * np.cumsum(f) / SR
    src = sum(np.sin(h * ph) / h ** 1.1 for h in range(1, 28))
    forms = {"o": [(430, 90), (780, 110), (2500, 200)], "u": [(320, 80), (700, 100), (2300, 200)], "a": [(700, 110), (1100, 120), (2500, 200)]}[vowel]
    out = np.zeros_like(src)
    for fc, bw in forms:
        out += bp(src, max(fc - bw, 50), fc + bw) * (0.6 if fc < 1500 else 0.2)
    return out * (1 + 0.1 * lp(r.standard_normal(len(t)), 8))


d = 14.0
t = tt(d)
chant = np.zeros_like(t)
melody = [(0.0, 110), (3.5, 123.5), (7.0, 98), (10.5, 110)]
for i, (f0, vw) in enumerate(((1.0, "o"), (1.5, "o"), (0.75, "u"), (2.0, "a"))):
    for k, (st, base) in enumerate(melody):
        n0 = int(st * SR)
        seg = voice(base * f0, 3.6, vw, seed=i * 10 + k)
        env = np.minimum(1, np.minimum(np.arange(len(seg)) / (SR * 0.5), (len(seg) - np.arange(len(seg))) / (SR * 0.5)))
        end = min(len(chant), n0 + len(seg))
        chant[n0:end] += (seg * env)[:end - n0] * (0.45 if i == 3 else 1.0)
env = np.minimum(1, t / 1.5)
save("chant", lp(chant * env, 3500))

# --- kuiskaukset (hengittävä kohina, vokaalimuotoinen) ---
def whisper(d, seed):
    r = np.random.default_rng(seed)
    t = tt(d)
    n = r.standard_normal(len(t))
    x = bp(n, 1200, 3500) * 0.6 + bp(n, 400, 900) * 0.8
    syll = np.zeros_like(t)
    for s in np.arange(0.1, d - 0.3, 0.33):
        syll += np.exp(-((t - s - r.uniform(0, 0.08)) ** 2) / (2 * 0.06 ** 2)) * r.uniform(0.5, 1.0)
    return x * np.minimum(1, syll)


save("whisper_1", whisper(2.4, 1))
save("whisper_2", whisper(3.0, 2))

# --- shamaanin mutina: matala vokaalinen murina, hitaasti vaihtuva ---
t = tt(6.0)
m = voice(82, 6.0, "o", vib=3.0, vibd=0.03, seed=3) + 0.6 * voice(123, 6.0, "u", vib=4.2, vibd=0.02, seed=4)
m *= 0.6 + 0.4 * np.sin(2 * np.pi * 2.3 * t) ** 2
save("mutter", lp(m * np.minimum(1, np.minimum(t / 0.8, (6.0 - t) / 0.8)), 2500))

# --- tuuli: silmukoituva 20 s, hitaasti vaihteleva ---
def wind(d, seed):
    r = np.random.default_rng(seed)
    n = r.standard_normal(int(SR * d))
    sp = np.fft.rfft(n)
    f = np.fft.rfftfreq(len(n), 1 / SR)
    g = 1.0 / np.maximum(f, 30.0) ** 0.9
    g[f < 40] = 0
    x = np.fft.irfft(sp * g, len(n))
    x /= np.abs(x).max()
    t = np.arange(len(n)) / SR
    return x * (0.55 + 0.45 * np.sin(2 * np.pi * t / (d / 3)) ** 2)


save("wind", wind(20.0, 7))

# --- veden alla: vaimea matala humina + hidas aaltoilu ---
t = tt(16.0)
u = lp(noise(16.0), 380, 2)
u = u / np.abs(u).max()
u *= 0.7 + 0.3 * np.sin(2 * np.pi * t / 4.0)
u += 0.25 * np.sin(2 * np.pi * 46 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 8.0))
save("underwater", u)

# --- kuplat: lyhyet "blub" ---
for i, f in enumerate((380, 520, 720)):
    t = tt(0.22)
    fr = f * (1 + 2.4 * t)
    x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 22) * (1 - np.exp(-t * 400))
    save("bubble_%d" % (i + 1), x)

# --- isku veteen: matala jysähdys + roiske ---
t = tt(2.2)
imp = drum(38, 2.2, 1.2, 0.0, 3.2) + lp(noise(2.2), 1400) * np.exp(-t * 6) * 0.45
save("impact_water", lp(imp, 1800))

# --- pinnan rikkoutuminen: vesiroiske ---
t = tt(1.4)
sp = hp(noise(1.4), 300) * np.exp(-t * 3.5) * (1 - np.exp(-t * 60))
save("surface_break", sp * 0.8 + lp(noise(1.4), 600) * np.exp(-t * 5) * 0.4)

# --- ensimmäinen henkäys ja itku (otos 1: vastasyntynyt) ---
t = tt(0.7)
gasp = bp(noise(0.7), 500, 3200) * np.sin(np.pi * np.minimum(t / 0.7, 1.0)) ** 1.5
save("newborn_gasp", gasp)

d = 2.6
t = tt(d)
f0 = np.zeros_like(t)
env = np.zeros_like(t)
for start, dur, base in ((0.0, 0.95, 440.0), (1.25, 1.1, 410.0)):
    m = (t >= start) & (t < start + dur)
    u = (t[m] - start) / dur
    f0[m] = base * (1.0 + 0.35 * np.sin(np.pi * u) - 0.12 * u) * (1 + 0.025 * np.sin(2 * np.pi * 6.5 * t[m]))
    env[m] = np.minimum(u / 0.08, 1.0) * np.clip((1 - u) / 0.35, 0, 1) ** 0.8
ph = 2 * np.pi * np.cumsum(f0) / SR
cry = sum(np.sin(ph * k) / (k ** 0.9) for k in range(1, 14))
cry = bp(cry, 350, 4200, 2) * env + bp(noise(d), 1500, 4500) * env * 0.12
save("newborn_cry", cry)
