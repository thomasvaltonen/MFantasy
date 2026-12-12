"""Syntetisoi äänet, joille ei ole valmista lähdettä (oma työ, CC0), ja tuo omista paketeista käyttämättömät lajiäänet.
Tulos: assets/audio/sfx/<tunnus>_<n>_cc0.wav (sama nimeämis- ja tasoitussääntö kuin tools/audio/import_owner_sfx.py).
Aja: python tools/audio/synth_sfx.py [tunnus ...]   (ilman tunnuksia korvaa saman tunnuksen aiemmat synteesitiedostot)"""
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


def _t(dur):
    n = int(dur * SR)
    return n, np.arange(n) / SR


def _thump(t, f0, f1, decay):
    f = f1 + (f0 - f1) * np.exp(-t * 30)
    return np.sin(TAU_ * np.cumsum(f) / SR) * np.exp(-t / decay)


def hit_flesh(rng):
    n, t = _t(0.22)
    return (_thump(t, 190, 70, 0.045) + band_noise(n, 200, 1400, rng) * np.exp(-t / 0.025) * 1.6) * env(n, 0.002, 0.05)


def hit_shell(rng):
    n, t = _t(0.24)
    v = band_noise(n, 1500, 5500, rng) * np.exp(-t / 0.012) * 2.0
    for tt in rng.uniform(0.02, 0.09, 4):   # the shell giving way
        v += band_noise(n, 900, 4200, rng) * np.where(t > tt, np.exp(-(t - tt) / 0.006), 0) * 1.4
    return (v + band_noise(n, 300, 900, rng) * np.exp(-t / 0.05) * 0.8) * env(n, 0.001, 0.05)


def hit_bone(rng):
    n, t = _t(0.25)
    v = band_noise(n, 2000, 6000, rng) * np.exp(-t / 0.008) * 1.6
    for f in rng.uniform(520, 1900, 4):
        v += np.sin(TAU_ * f * t) * np.exp(-t / rng.uniform(0.015, 0.05)) * 0.45
    return v * env(n, 0.001, 0.05)


def hit_stone(rng):
    n, t = _t(0.32)
    v = _thump(t, 130, 55, 0.07) + band_noise(n, 500, 3000, rng) * np.exp(-t / 0.018) * 1.5
    for tt in rng.uniform(0.04, 0.2, 6):   # chips falling
        v += band_noise(n, 1200, 4000, rng) * np.where(t > tt, np.exp(-(t - tt) / 0.007), 0) * 0.5
    return v * env(n, 0.001, 0.08)


def hit_spirit(rng):
    n, t = _t(0.4)
    f = rng.uniform(620, 760) * np.exp(-t * 2.2)
    tone = np.sin(TAU_ * np.cumsum(f) / SR) * (1 + 0.5 * np.sin(TAU_ * 27 * t))
    return (tone * 0.6 + band_noise(n, 2500, 7000, rng) * 0.9) * np.exp(-t / 0.11) * env(n, 0.004, 0.12)


def hit_heavy(rng):
    n, t = _t(0.38)
    return (_thump(t, 150, 38, 0.11) * 1.4 + band_noise(n, 60, 500, rng) * np.exp(-t / 0.06)) * env(n, 0.002, 0.1)


def cast_fire(rng):
    n, t = _t(0.55)
    return (band_noise(n, 300, 2600, rng) * np.sin(np.clip(t / 0.55, 0, 1) * np.pi) ** 1.5 + _thump(t, 220, 90, 0.2) * 0.5) * env(n, 0.03, 0.15)


def burst_fire(rng):
    n, t = _t(0.9)
    v = _thump(t, 120, 34, 0.2) * 1.5 + band_noise(n, 80, 1800, rng) * np.exp(-t / 0.18) * 1.5
    for tt in rng.uniform(0.1, 0.7, 14):   # crackle
        v += band_noise(n, 1500, 5000, rng) * np.where(t > tt, np.exp(-(t - tt) / 0.005), 0) * 0.45
    return v * env(n, 0.003, 0.3)


def spit_venom(rng):
    n, t = _t(0.3)
    f = 260 + 520 * np.exp(-t * 14)
    return (np.sin(TAU_ * np.cumsum(f) / SR) * np.exp(-t / 0.07) * 0.6 + band_noise(n, 900, 5000, rng) * np.exp(-t / 0.08)) * env(n, 0.01, 0.08)


def splash_venom(rng):
    n, t = _t(0.7)
    v = band_noise(n, 400, 2600, rng) * np.exp(-t / 0.07) * 1.5
    v += band_noise(n, 3000, 8000, rng) * np.exp(-t / 0.3) * 0.5   # sizzle
    return v * env(n, 0.003, 0.2)


def root_burst(rng):
    n, t = _t(0.8)
    v = _thump(t, 100, 45, 0.12) + band_noise(n, 150, 900, rng) * np.exp(-t / 0.25) * 0.9
    for tt in np.sort(rng.uniform(0.03, 0.55, 16)):   # wood creaking and snapping
        v += band_noise(n, 600, 2600, rng) * np.where(t > tt, np.exp(-(t - tt) / 0.01), 0) * 0.9
    return v * env(n, 0.004, 0.2)


def summon_rise(rng):
    n, t = _t(1.4)
    rise = np.clip(t / 0.9, 0, 1)
    v = band_noise(n, 100, 1500, rng) * rise ** 2 * np.exp(-np.maximum(t - 0.9, 0) / 0.18)
    v += np.sin(TAU_ * np.cumsum(55 + 110 * rise) / SR) * rise * np.exp(-np.maximum(t - 0.9, 0) / 0.25) * 0.8
    v += _thump(np.maximum(t - 0.9, 0), 140, 40, 0.15) * (t > 0.9) * 1.2
    return v * env(n, 0.05, 0.3)


def blood_rush(rng):
    n, t = _t(1.0)
    v = np.zeros(n)
    for tt in (0.0, 0.17, 0.46, 0.63):   # two racing heartbeats
        v += _thump(np.maximum(t - tt, 0), 95, 42, 0.06) * (t > tt)
    return (v + band_noise(n, 150, 700, rng) * np.clip(t / 0.5, 0, 1) * 0.35) * env(n, 0.002, 0.25)


def talk(rng):
    n, t = _t(0.16)
    f = rng.uniform(210, 250) * (1 + 0.12 * np.sin(TAU_ * 9 * t))
    tone = np.sin(TAU_ * np.cumsum(f) / SR)
    return (tone + 0.4 * np.sin(2 * TAU_ * np.cumsum(f) / SR)) * np.sin(np.clip(t / 0.16, 0, 1) * np.pi) * 0.7


def pickup_item(rng):
    n, t = _t(0.22)
    v = band_noise(n, 1200, 4500, rng) * np.exp(-t / 0.018)
    v += np.sin(TAU_ * 740 * t) * np.exp(-t / 0.05) * 0.4 + np.sin(TAU_ * 1110 * t) * np.where(t > 0.05, np.exp(-(t - 0.05) / 0.06), 0) * 0.4
    return v * env(n, 0.002, 0.05)


def land(rng):
    n, t = _t(0.22)
    return (_thump(t, 130, 55, 0.04) + band_noise(n, 200, 1600, rng) * np.exp(-t / 0.035)) * env(n, 0.001, 0.06)


def denied(rng):
    n, t = _t(0.14)
    return (_thump(t, 120, 90, 0.05) + np.sin(TAU_ * 160 * t) * np.exp(-t / 0.04) * 0.3) * env(n, 0.004, 0.05)


def skill_ready(rng):
    n, t = _t(0.3)
    return (np.sin(TAU_ * 880 * t) * np.exp(-t / 0.07) + np.sin(TAU_ * 1320 * t) * np.where(t > 0.06, np.exp(-(t - 0.06) / 0.1), 0)) * env(n, 0.003, 0.08) * 0.5


def evolve_reveal(rng):
    n, t = _t(2.2)
    v = _thump(t, 110, 32, 0.45) * 1.3 + band_noise(n, 80, 900, rng) * np.exp(-t / 0.35)
    return v * env(n, 0.003, 0.6)   # a deep strike and its rumble only: no chord, which rang like bells (user 11.12.)


def area_arrive(rng):
    n, t = _t(1.8)
    swell = np.sin(np.clip(t / 1.8, 0, 1) * np.pi) ** 1.5
    v = np.sin(TAU_ * 73.4 * t) + 0.6 * np.sin(TAU_ * 110.0 * t) + 0.25 * np.sin(TAU_ * 220.3 * t)
    return (v * 0.4 + band_noise(n, 200, 900, rng) * 0.2) * swell * env(n, 0.1, 0.4)


# --- The crystal wyrm (12.12.2026, r4: the Delver) -----------------------------------------------------------------------------------
def wyrm_rumble(rng):
    """Something big moving through the rock under you: a sub-bass swell with crumbling grit on top, 2.4-3.4 s."""
    dur = rng.uniform(2.4, 3.4)
    n, t = _t(dur)
    swell = np.sin(np.clip(t / dur, 0, 1) * np.pi) ** 0.8
    f0 = rng.uniform(28, 40)
    sub = np.sin(TAU_ * np.cumsum(f0 + 6 * np.sin(TAU_ * 0.7 * t)) / SR)
    rock = band_noise(n, 40, 260, rng) * (0.6 + 0.4 * np.abs(np.sin(TAU_ * rng.uniform(2, 4) * t)))
    v = sub * 0.9 + rock * 1.3
    grit = np.zeros(n)
    for tt in rng.uniform(0.1, dur - 0.1, rng.integers(14, 26)):
        c = band_noise(int(0.04 * SR), 900, 3500, rng) * np.exp(-np.arange(int(0.04 * SR)) / SR / 0.006) * rng.uniform(0.2, 0.5)
        i = int(tt * SR)
        grit[i:i + len(c)] += c[: n - i]
    return (v + grit * np.std(v) * 4) * swell * env(n, 0.3, 0.6)


def wyrm_burst(rng):
    """The floor bursting open: a deep blow, a crack and falling stone."""
    n, t = _t(1.6)
    blow = _thump(t, 120, 34, 0.35) * 1.4
    crack = band_noise(n, 300, 5000, rng) * np.exp(-t / 0.09)
    fall = np.zeros(n)
    for tt in np.sort(rng.uniform(0.15, 1.4, rng.integers(18, 30))):
        c = band_noise(int(0.05 * SR), 500, 2600, rng) * np.exp(-np.arange(int(0.05 * SR)) / SR / 0.01) * rng.uniform(0.15, 0.5) * np.exp(-tt / 0.8)
        i = int(tt * SR)
        fall[i:i + len(c)] += c[: n - i]
    return (blow + crack * 0.9 + fall * 2.0) * env(n, 0.002, 0.4)


def wyrm_call(rng):
    """Its voice: a slow, grinding bellow from a throat of stone, with a glassy scrape in it (no tones that ring)."""
    dur = rng.uniform(1.6, 2.4)
    n, t = _t(dur)
    f = rng.uniform(52, 70) * (1.0 + 0.25 * np.sin(np.clip(t / dur, 0, 1) * np.pi)) * (1.0 + 0.04 * np.sin(TAU_ * 7 * t))
    throat = np.sign(np.sin(TAU_ * np.cumsum(f) / SR)) * 0.35 + np.sin(TAU_ * np.cumsum(f) / SR)
    throat *= band_noise(n, 60, 700, rng) * 2.5 + 0.4
    glass = band_noise(n, 2500, 6500, rng) * (0.5 + 0.5 * np.sin(TAU_ * rng.uniform(18, 30) * t)) * 0.35
    shape = np.minimum(1.0, t / (dur * 0.2)) * (1.0 - 0.6 * np.clip((t - dur * 0.5) / (dur * 0.5), 0, 1))
    return (throat + glass) * shape * env(n, 0.05, 0.5)


def wyrm_rattle(rng):
    """The crystal plates along its neck shivering: a fast dry rattle, rising and falling (it is listening, or about to strike)."""
    dur = rng.uniform(0.9, 1.4)
    n, t = _t(dur)
    v = np.zeros(n)
    rate = rng.uniform(38, 55)
    k = 0.0
    while k < dur - 0.03:
        c = click(rng, 2200, 5200, 0.002, 0.006) * rng.uniform(0.4, 1.0)
        i = int(k * SR)
        v[i:i + len(c)] += c[: n - i]
        k += rng.uniform(0.6, 1.4) / rate
    shape = np.sin(np.clip(t / dur, 0, 1) * np.pi) ** 0.6
    return v * shape * env(n, 0.02, 0.15)


def slab_ring(rng):
    """A listening slab of the dwarf sanctuary struck by a foot: a hollow stone gong with a bronze ring in it, long and clear."""
    dur = rng.uniform(1.6, 2.2)
    n, t = _t(dur)
    f0 = rng.uniform(310, 360)
    v = np.zeros(n)
    for k, (mult, amp, dec) in enumerate([(1.0, 1.0, 1.1), (2.76, 0.5, 0.7), (5.4, 0.25, 0.35), (8.9, 0.12, 0.2)]):
        v += amp * np.sin(2 * np.pi * f0 * mult * t + rng.uniform(0, 6.28)) * np.exp(-t / dec)
    v += band_noise(n, 200, 1200, rng) * np.exp(-t / 0.03) * 0.6   # the knock of the foot
    return v * env(n, 0.002, 0.3)


SYNTH = [("talk", talk, 3, 171), ("pickup_item", pickup_item, 2, 173), ("land", land, 3, 181), ("denied", denied, 1, 191),
         ("skill_ready", skill_ready, 1, 193), ("evolve_reveal", evolve_reveal, 1, 197), ("area_arrive", area_arrive, 1, 199), ("hit_flesh", hit_flesh, 3, 101), ("hit_shell", hit_shell, 3, 103), ("hit_bone", hit_bone, 3, 107), ("hit_stone", hit_stone, 3, 109),
         ("hit_spirit", hit_spirit, 3, 113), ("hit_heavy", hit_heavy, 2, 127), ("cast_fire", cast_fire, 1, 131), ("burst_fire", burst_fire, 2, 137),
         ("spit_venom", spit_venom, 2, 139), ("splash_venom", splash_venom, 2, 149), ("root_burst", root_burst, 2, 151),
         ("summon_rise", summon_rise, 1, 157), ("blood_rush", blood_rush, 1, 163), ("voice_hiss", hiss, 5, 11), ("voice_rattle", rattle, 5, 23), ("voice_chitter", chitter, 4, 37), ("voice_grind", grind, 5, 71),
         ("wyrm_rumble", wyrm_rumble, 3, 211), ("wyrm_burst", wyrm_burst, 2, 223), ("wyrm_call", wyrm_call, 3, 227), ("wyrm_rattle", wyrm_rattle, 3, 229), ("slab_ring", slab_ring, 2, 233)]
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

if __name__ == "__main__" and len(sys.argv) > 1:   # vain annetut synteesitunnukset (muut tiedostot ennallaan): python tools/audio/synth_sfx.py voice_grind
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
