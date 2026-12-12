"""Ulkoalueen taustaääni (tunnelma outdoor_1): tuuli, lehtien havina ja harvat linnunäänet. Generoitu tässä skriptissä (CC0, ei ulkoisia näytteitä).
Silmukoituu saumattomasti (suodatus FFT:llä, modulaatiot jaksoltaan jakajia, linnut kierretään modulolla).
Käyttö: python tools/audio/gen_outdoor_ambience.py"""
import wave
import numpy as np

SR = 44100
DUR = 60.0
N = int(SR * DUR)
rng = np.random.default_rng(22112026)
t = np.arange(N) / SR


def band_noise(lo, hi, seed):
    r = np.random.default_rng(seed)
    sp = np.fft.rfft(r.standard_normal(N))
    f = np.fft.rfftfreq(N, 1 / SR)
    g = np.zeros_like(f)
    g[(f >= lo) & (f <= hi)] = 1.0
    g = np.convolve(g, np.hanning(401) / np.hanning(401).sum(), mode="same")
    g /= np.maximum(f, 20.0) ** 0.5   # vaaleahko, ei liian kirkas
    x = np.fft.irfft(sp * g, N)
    return x / np.abs(x).max()


def lfo(period, phase=0.0):
    return 0.5 + 0.5 * np.sin(2 * np.pi * t / period + phase)   # period jakaa 60 s


out = np.zeros((N, 2))
for ch, seed in enumerate((1, 2)):
    wind = band_noise(80, 900, seed) * (0.45 + 0.55 * lfo(20.0, ch) * lfo(12.0, 1.3 + ch))
    leaves = band_noise(2500, 7500, seed + 10) * (0.10 + 0.10 * lfo(15.0, 0.7 + ch)) * (0.6 + 0.4 * lfo(5.0, ch * 2.0))
    out[:, ch] = wind * 0.9 + leaves

# linnut: lyhyet viserrykset (taajuuskaarilla), vaihtelevaa sijaintia stereossa
def chirp(f0, f1, dur, vib=0.0):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    f = f0 + (f1 - f0) * (tt / dur) ** 1.5 + vib * np.sin(2 * np.pi * 38 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * np.arange(n) / n) ** 2
    return np.sin(ph) * env


for k in range(26):
    start = int(rng.uniform(0, N))
    base = rng.uniform(2200, 4600)
    pan = rng.uniform(0.15, 0.85)
    gain = rng.uniform(0.03, 0.09)
    phrase = np.zeros(0)
    for j in range(rng.integers(2, 6)):
        c = chirp(base * rng.uniform(0.9, 1.2), base * rng.uniform(1.1, 1.6), rng.uniform(0.07, 0.16), rng.uniform(0, 160))
        phrase = np.concatenate([phrase, c, np.zeros(int(SR * rng.uniform(0.04, 0.12)))])
    idx = (start + np.arange(len(phrase))) % N   # kierre: silmukka pysyy saumattomana
    out[idx, 0] += phrase * gain * (1 - pan)
    out[idx, 1] += phrase * gain * pan

rms = np.sqrt((out ** 2).mean())
out *= 10 ** (-29 / 20) / rms   # RMS -29 dBFS (muiden tunnelmien välissä)
out = np.clip(out, -0.95, 0.95)
pcm = (out * 32767).astype("<i2")
w = wave.open("assets/audio/mood/outdoor_1_cc0.wav", "wb")
w.setnchannels(2)
w.setsampwidth(2)
w.setframerate(SR)
w.writeframes(pcm.tobytes())
w.close()
print("ok", round(float(np.abs(out).max()), 2))
