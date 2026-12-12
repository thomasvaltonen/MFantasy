"""UI-äänet (ui_hover, ui_click, ui_open, ui_close, ui_error, ui_reward) käyttäjän äänipaketeista assets/audio/sfx/owner/:
leikkaus, pehmennys (alipäästö), kääntö (sulku), tasaus (tools/audio/import_owner_sfx.py:n RMS ja huippu). Aja: python -I tools/audio/import_ui_sfx.py
Valinnat on tehty äänen ominaisuuksista (kesto, taajuus, verhokäyrä), ei kuuntelemalla: arvioi korvalla ja vaihda tarvittaessa SETS-taulukosta.
Lopullinen taso asetetaan data/audio.json (gain_db)."""
import os, sys, importlib.util
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aiff_read import read_aiff

spec = importlib.util.spec_from_file_location("imp", os.path.join(os.path.dirname(os.path.abspath(__file__)), "import_owner_sfx.py"))
imp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(imp)

O = imp.ROOT + "owner/"
RPG = O + "RPG Sound Pack/"
FAN = O + "Fantasy Sound Library/Wav/"
UIS = O + "UI and system sounds/"


def load(path):
    return read_aiff(path) if path.lower().endswith(".aif") else imp.read(path)


def lowpass(v, sr, hz):
    n = len(v)
    f = np.fft.rfft(v)
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    f *= 1.0 / (1.0 + (fr / hz) ** 4)     # pehmeä 4. asteen alipäästö
    return np.fft.irfft(f, n).astype(np.float32)


def build(path, max_s, lp=None, reverse=False):
    v, sr = load(path)
    pk = float(np.abs(v).max())
    idx = np.where(np.abs(v) > 0.02 * pk)[0]
    v = v[max(idx[0] - int(0.003 * sr), 0): idx[-1] + int(0.03 * sr)].copy()
    if max_s and len(v) > max_s * sr:
        v = v[: int(max_s * sr)]
    if lp:
        v = lowpass(v, sr, lp)
    if reverse:
        v = v[::-1].copy()
        a = int(0.015 * sr)
        v[:a] *= np.linspace(0, 1, a)
    fade = int(min(0.02, len(v) / sr / 4) * sr)
    if fade > 0:
        v[-fade:] *= np.linspace(1, 0, fade)
        v[:int(0.002 * sr)] *= np.linspace(0, 1, int(0.002 * sr))
    rms = float(np.sqrt(np.mean(v ** 2)) + 1e-9)
    gain = 10 ** (imp.TARGET_RMS_DB / 20) / rms
    peak = float(np.abs(v).max() * gain)
    lim = 10 ** (imp.PEAK_DB / 20)
    if peak > lim:
        gain *= lim / peak
    return v * gain, sr


# (tunnus, lisenssi, [(lähde, enimmäispituus s, alipäästö Hz, käännetty)])
SETS = [
    ("ui_hover", "cc0", [(RPG + "interface/interface1.wav", 0.07, 4500, False), (RPG + "inventory/wood-small.wav", 0.07, 3500, False)]),
    ("ui_click", "cc0", [(RPG + "interface/interface4.wav", 0.18, None, False), (RPG + "interface/interface5.wav", 0.18, None, False), (RPG + "interface/interface3.wav", 0.15, None, False)]),
    ("ui_open", "by", [(FAN + "Inventory_Open_00.wav", 0.3, None, False)]),
    ("ui_open", "cc0", [(RPG + "inventory/cloth.wav", 0.3, 5000, False)]),
    ("ui_close", "by", [(FAN + "Inventory_Open_00.wav", 0.22, 4500, True)]),
    ("ui_close", "cc0", [(RPG + "inventory/cloth.wav", 0.22, 4500, True)]),
    ("ui_error", "cc0", [(UIS + "Downer01.aif", 0.35, 3000, False), (RPG + "interface/interface6.wav", 0.14, None, False)]),
    ("ui_reward", "cc0", [(UIS + "Upper01.aif", 1.3, None, False), (UIS + "Rise05.aif", 1.2, None, False)]),
]

if __name__ == "__main__":
    counters = {}
    for sid, lic, files in SETS:
        n = counters.get(sid, 0)
        for path, mx, lp, rev in files:
            n += 1
            v, sr = build(path, mx, lp, rev)
            out = f"{imp.ROOT}{sid}_{n}_{lic}.wav"
            imp.write(v, sr, out)
            print(out, round(len(v) / sr, 2), "s", os.path.basename(path), "(käännetty)" if rev else "")
        counters[sid] = n
