"""Syntetisoi äänet, joille ei ole valmista lähdettä (oma työ, CC0), ja tuo omista paketeista käyttämättömät lajiäänet.
Tulos: assets/audio/sfx/<tunnus>_<n>_cc0.wav (sama nimeämis- ja tasoitussääntö kuin tools/import_owner_sfx.py).
Aja: python tools/synth_sfx.py [tunnus ...]   (ilman tunnuksia korvaa saman tunnuksen aiemmat synteesitiedostot)"""
import os, sys, glob
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from import_owner_sfx import process, write, ROOT, RPG, TARGET_RMS_DB, PEAK_DB

SR = 44100
TAU_ = 2 * np.pi


def band_noise(n, lo, hi, rng):
    """Valkoinen kohina rajattuna taajuuskaistalle (FFT-suodatus, pehmeät reunat)."""
    x = rng.standard_normal(n)
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(n, 1 / SR)
    w = np.clip((fr - lo * 0.8) / (lo * 0.2 + 1e-9), 0, 1) * np.clip((hi * 1.2 - fr) / (hi * 0.2 + 1e-9), 0, 1)
    return np.fft.irfft(f * w, n)


def env(n, att, rel):
    e = np.ones(n)
    a = max(int(att * SR), 1)
    r = max(int(rel * SR), 1)
    e[:a] = np.linspace(0, 1, a) ** 1.5
    e[-r:] *= np.linspace(1, 0, r) ** 2
    return e


def hiss(rng):
    """Liskon sihinä: korkea kohinakaista, nopea nousu, värisevä voimakkuus, pehmeä häivytys; matala kurkkukaista alla."""
    dur = rng.uniform(0.5, 0.85)
    n = int(dur * SR)
    t = np.arange(n) / SR
    hi = band_noise(n, rng.uniform(2800, 3800), rng.uniform(7000, 9500), rng)
    throat = band_noise(n, 700, 1600, rng) * 0.25
    trem = 1.0 + 0.18 * np.sin(2 * np.pi * rng.uniform(9, 16) * t + rng.uniform(0, 6))
    # sihinä voimistuu ensin ja hiipuu (puhallus)
    shape = np.minimum(1.0, t / (dur * 0.25)) * (1.0 - 0.55 * np.clip((t - dur * 0.4) / (dur * 0.6), 0, 1))
    return (hi + throat) * trem * shape * env(n, 0.03, 0.12)


def click(rng, f_lo, f_hi, dec_lo, dec_hi):
    """Yksi kova naksahdus: 2-3 vaimenevaa resonanssia + lyhyt kohinapurske."""
    dur = 0.06
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for _ in range(rng.integers(2, 4)):
        f = rng.uniform(f_lo, f_hi)
        s += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / rng.uniform(dec_lo, dec_hi)) * rng.uniform(0.5, 1.0)
    burst = rng.standard_normal(n) * np.exp(-t / 0.002) * 0.6
    return s + burst


def rattle(rng):
    """Luiden kalina: 10-22 naksahdusta ryppäinä 0,4-0,7 s aikana, voimakkuus hiipuu."""
    dur = rng.uniform(0.4, 0.7)
    n = int((dur + 0.08) * SR)
    out = np.zeros(n)
    k = rng.integers(10, 23)
    times = np.sort(np.concatenate([rng.uniform(0, dur * 0.35, k // 2), rng.uniform(dur * 0.2, dur, k - k // 2)]))
    for tt in times:
        c = click(rng, 1200, 4200, 0.006, 0.02) * rng.uniform(0.35, 1.0) * (1.0 - 0.6 * tt / dur)
        i = int(tt * SR)
        out[i:i + len(c)] += c[: n - i]
    return out


def chitter(rng):
    """Hämähäkin naksutus: nopea pienten naksahdusten sarja (25-45 /s), kahdessa purskeessa."""
    dur = rng.uniform(0.3, 0.55)
    n = int((dur + 0.05) * SR)
    out = np.zeros(n)
    rate = rng.uniform(25, 45)
    tt = 0.0
    gap = rng.uniform(0.35, 0.6) * dur
    while tt < dur:
        if not (gap < tt < gap + 0.06):
            c = click(rng, 3000, 6500, 0.002, 0.005) * rng.uniform(0.5, 1.0)
            i = int(tt * SR)
            out[i:i + len(c)] += c[: n - i]
        tt += rng.uniform(0.7, 1.3) / rate
    return out


def grind(rng):
    """Kivikolossin ääni (7.12.2026, golem-perhe): hidas kivien hankaus (matala kaistakohina, epäsäännöllinen raapiva amplitudi),
    alla jyrinä ja päällä muutama pieni murtuva naksahdus (soraa irtoaa). 0,6-1,1 s."""
    dur = rng.uniform(0.6, 1.1)
    n = int(dur * SR)
    t = np.arange(n) / SR
    body = band_noise(n, 70, 520, rng)
    # raapiva liike: 3-6 hidasta painallusta, jokaisessa nopeaa nykinää (stick-slip)
    pushes = np.zeros(n)
    for c in np.sort(rng.uniform(0.05, 0.85, rng.integers(3, 7))) * dur:
        w = rng.uniform(0.08, 0.22)
        pushes += np.exp(-0.5 * ((t - c) / w) ** 2) * rng.uniform(0.5, 1.0)
    jitter = 0.6 + 0.4 * np.abs(np.sin(TAU_ * rng.uniform(14, 26) * t + rng.uniform(0, 6))) ** 3
    v = body * pushes * jitter
    f0 = rng.uniform(38, 55)
    v += 0.45 * np.sin(TAU_ * f0 * t + 0.8 * np.sin(TAU_ * 3.1 * t)) * pushes / (pushes.max() + 1e-9) * np.std(v) * 2.5
    for tt in rng.uniform(0.1, dur - 0.05, rng.integers(2, 6)):
        c = band_noise(len(click(rng, 600, 1800, 0.004, 0.012)), 300, 1800, rng) * np.exp(-np.arange(int(0.06 * SR)) / SR / 0.008) * rng.uniform(0.3, 0.6) * np.std(v) * 3
        i = int(tt * SR)
        v[i:i + len(c)] += c[: n - i]
    return v * env(n, 0.06, 0.25)


def level(v):
    rms = float(np.sqrt(np.mean(v ** 2)) + 1e-9)
    g = 10 ** (TARGET_RMS_DB / 20) / rms
    pk = float(np.abs(v).max() * g)
    lim = 10 ** (PEAK_DB / 20)
    if pk > lim:
        g *= lim / pk
    return v * g


SYNTH = [("voice_hiss", hiss, 5, 11), ("voice_rattle", rattle, 5, 23), ("voice_chitter", chitter, 4, 37), ("voice_grind", grind, 5, 71)]
# omista paketeista (CC0, RPG Sound Pack): käyttämättömät haamuäänet ja kovakuoriaisen puraisut
OWNED = [
    ("voice_wraith", [(RPG + f"NPC/shade/shade{i}.wav", 1.0) for i in (3, 5, 7, 9, 11, 13)]),
    ("voice_chitter", [(RPG + f"NPC/beetle/bite-small{s}.wav", 0.5) for s in ("", "2", "3")]),
]

# Johdetut äänet (6.12.2026, docs/plans/world/suunnitelma_torni.md T5): kirottujen perheääni goblinin äänistä (CC-BY, nimeäminen kuten lähteellä):
# takaperin ja hidastettuna (mutina, joka ei ole puhetta) + kuiskaava kohinakerros tavujen tahdissa.
def cursed_from(path, rng):
    import wave as _w
    w = _w.open(path, "rb"); sr = w.getframerate(); raw = w.readframes(w.getnframes()); ch = w.getnchannels(); w.close()
    v = np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0
    if ch > 1:
        v = v.reshape(-1, ch).mean(axis=1)
    v = v[::-1]
    slow = rng.uniform(0.74, 0.86)
    idx = np.arange(0, len(v) - 1, slow)
    v = np.interp(idx, np.arange(len(v)), v)
    n = len(v)
    syl = 0.5 + 0.5 * np.sin(np.arange(n) / sr * 2 * np.pi * rng.uniform(4.0, 6.5))
    breath = band_noise(n, 1800, 5200, rng) * syl * 0.25 * float(np.abs(v).max() + 1e-6)
    return np.resize(v + breath, n) * env(n, 0.02, 0.12), sr


DERIVED = [("voice_cursed", "by", [ROOT + f"voice_goblin_{i}_by.wav" for i in range(1, 6)], 61)]

if __name__ == "__main__" and len(sys.argv) > 1:   # vain annetut synteesitunnukset (muut tiedostot ennallaan): python tools/synth_sfx.py voice_grind
    for sid, fn, count, seed in SYNTH:
        if sid not in sys.argv[1:]:
            continue
        for f in glob.glob(f"{ROOT}{sid}_*_cc0.wav"):
            os.remove(f)
        rng = np.random.default_rng(seed)
        for k in range(count):
            out = f"{ROOT}{sid}_{k + 1}_cc0.wav"
            v = level(fn(rng))
            write(v, SR, out)
            print(out, round(len(v) / SR, 2), "s (synteesi)")
elif __name__ == "__main__":
    for sid in {s[0] for s in SYNTH} | {o[0] for o in OWNED}:
        for f in glob.glob(f"{ROOT}{sid}_*_cc0.wav"):
            os.remove(f)
    for sid, fn, count, seed in SYNTH:
        rng = np.random.default_rng(seed)
        for k in range(count):
            out = f"{ROOT}{sid}_{k + 1}_cc0.wav"
            v = level(fn(rng))
            write(v, SR, out)
            print(out, round(len(v) / SR, 2), "s (synteesi)")
    for sid, lic, files, seed in DERIVED:
        for f in glob.glob(f"{ROOT}{sid}_*_{lic}.wav"):
            os.remove(f)
        rng = np.random.default_rng(seed)
        for k, path in enumerate(files):
            v, sr = cursed_from(path, rng)
            out = f"{ROOT}{sid}_{k + 1}_{lic}.wav"
            write(level(v), sr, out)
            print(out, round(len(v) / sr, 2), "s (johdettu)", os.path.basename(path))
    for sid, files in OWNED:
        n = len(glob.glob(f"{ROOT}{sid}_*_cc0.wav")) + 1
        for path, mx in files:
            r = process(path, mx)
            if r is None:
                print("TYHJÄ", path)
                continue
            v, sr = r
            out = f"{ROOT}{sid}_{n}_cc0.wav"
            write(v, sr, out)
            print(out, round(len(v) / sr, 2), "s", os.path.basename(path))
            n += 1
