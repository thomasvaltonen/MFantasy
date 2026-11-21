"""Tuo assets/audio/sfx/owner/ -äänipaketeista valitut äänet pelin nimeämissäännön mukaisiksi (<tunnus>_<n>_<lisenssi>.wav):
leikkaa hiljaisuus, rajaa pituus, tasaa RMS-taso ja rajoita huippu. Aja: python tools/import_owner_sfx.py"""
import wave, struct, os, sys, numpy as np
ROOT = "assets/audio/sfx/"
RPG = ROOT + "owner/RPG Sound Pack/"
FAN = ROOT + "owner/Fantasy Sound Library/Wav/"
TARGET_RMS_DB = -21.0   # kaikkien uusien tiedostojen tavoitetaso (aktiivinen osa)
PEAK_DB = -1.5

def read(path):
    w = wave.open(path)
    n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
    raw = w.readframes(n); w.close()
    if sw == 3:
        a = np.frombuffer(raw, dtype=np.uint8).reshape(-1, 3).astype(np.int32)
        v = (a[:, 0] | (a[:, 1] << 8) | (a[:, 2] << 16)); v = np.where(v >= 1 << 23, v - (1 << 24), v).astype(np.float32) / (1 << 23)
    elif sw == 2:
        v = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    elif sw == 1:
        v = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128) / 128.0
    else:
        v = np.frombuffer(raw, dtype=np.int32).astype(np.float32) / 2147483648.0
    v = v.reshape(-1, ch).mean(axis=1)   # mono
    return v, sr

def process(path, max_s):
    v, sr = read(path)
    thr = 0.01 * max(np.abs(v).max(), 1e-6)
    idx = np.where(np.abs(v) > thr)[0]
    if len(idx) == 0:
        return None
    v = v[max(idx[0] - int(0.005 * sr), 0): idx[-1] + int(0.05 * sr)]
    if max_s and len(v) > max_s * sr:
        v = v[: int(max_s * sr)]
    fade = int(0.02 * sr)
    if len(v) > fade * 2:
        v[-fade:] *= np.linspace(1, 0, fade)
        v[:int(0.002 * sr)] *= np.linspace(0, 1, int(0.002 * sr))
    rms = float(np.sqrt(np.mean(v ** 2)) + 1e-9)
    gain = 10 ** (TARGET_RMS_DB / 20) / rms
    peak = float(np.abs(v).max() * gain)
    lim = 10 ** (PEAK_DB / 20)
    if peak > lim:
        gain *= lim / peak
    v = v * gain
    return v, sr

def write(v, sr, out):
    pcm = np.clip(v, -1, 1)
    w = wave.open(out, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
    w.writeframes((pcm * 32767).astype(np.int16).tobytes()); w.close()

# (tunnus, lisenssi, [(tiedosto, enimmäispituus s)])
SETS = [
    ("growl_medium", "cc0", [(RPG + f"NPC/ogre/ogre{i}.wav", 1.6) for i in range(1, 6)]),
    ("growl_low", "cc0", [(RPG + f"NPC/gutteral beast/mnstr{i}.wav", 1.0) for i in (1, 3, 5, 7, 9, 11)]),
    ("roar", "cc0", [(RPG + f"NPC/giant/giant{i}.wav", 3.0) for i in range(1, 6)]),
    ("notice", "cc0", [(RPG + f"NPC/shade/shade{i}.wav", 0.7) for i in (2, 4, 6, 8, 10)]),
    ("telegraph", "cc0", [(RPG + "NPC/gutteral beast/mnstr8.wav", 0.6), (RPG + "NPC/gutteral beast/mnstr6.wav", 0.6), (RPG + "NPC/shade/shade1.wav", 0.6)]),   # nouseva, lyhyt varoitus; ei samaa kuin swing_* (22.11.)
    ("cocoon", "cc0", [(RPG + f"NPC/slime/slime{i}.wav", 1.4) for i in (1, 2, 3)]),
    ("dissolve", "cc0", [(RPG + f"NPC/slime/slime{i}.wav", 1.6) for i in (6, 8, 9)] + [(RPG + "inventory/bubble3.wav", 1.2)]),
    ("collapse", "cc0", [(RPG + "inventory/cloth-heavy.wav", 1.2), (RPG + "inventory/armor-light.wav", 1.2), (RPG + "inventory/chainmail1.wav", 1.2)]),
    ("voice_goblin", "by", [(FAN + f"Goblin_0{i}.wav", 0.9) for i in range(5)]),
    ("step_dirt", "by", [(FAN + f"Footsteps/Footstep_Dirt_0{i}.wav", 0.5) for i in range(5)]),
    ("step_water", "by", [(FAN + f"Footsteps/Footstep_Water_0{i}.wav", 0.6) for i in range(4)]),
    ("pickup_coin", "cc0", [(RPG + "inventory/coin.wav", 0.5), (RPG + "inventory/coin2.wav", 0.5), (RPG + "inventory/coin3.wav", 0.5)]),
]
if __name__ == "__main__":
    start = {"step_dirt": 2}   # olemassa olevat step_dirt_1_cc0: uudet numeroidaan 2->
    for sid, lic, files in SETS:
        n0 = start.get(sid, 1)
        # olemassa olevien saman tunnuksen tiedostojen numerot eivät saa törmätä
        existing = [f for f in os.listdir(ROOT) if f.startswith(sid + "_") and f.split("_")[-1].split(".")[0] in ("cc0", "by", "nc") and not f.endswith(".import")]
        n = max([int(f.split("_")[-2]) for f in existing] + [0]) + 1 if existing else 1
        for path, mx in files:
            r = process(path, mx)
            if r is None:
                print("TYHJÄ", path); continue
            v, sr = r
            out = f"{ROOT}{sid}_{n}_{lic}.wav"
            if os.path.exists(out):
                n += 1; out = f"{ROOT}{sid}_{n}_{lic}.wav"
            write(v, sr, out)
            print(out, round(len(v) / sr, 2), "s", os.path.basename(path))
            n += 1
