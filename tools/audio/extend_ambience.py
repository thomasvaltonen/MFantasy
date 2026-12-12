"""Stretches a short ambience recording into a long seamless loop (11.12.2026: the 9.5 s Crystal Deep loop was tiring to hear).

Overlapping 7 s grains are taken from different points of the recording at slightly different speeds and crossfaded at equal power; the
last grain wraps round into the first, so the result loops without a seam. The top is softened and the level matched to the other moods.

    python tools/audio/extend_ambience.py assets/_source/used/ambience/cave_1_original_cc0.wav assets/audio/mood/cave_1_cc0.wav
"""
import struct
import sys
import wave

import numpy as np

SR = 48000
GRAIN_S, HOP_S, GRAINS = 7.0, 3.5, 21   # 73.5 s
RATES = (0.84, 0.92, 1.0)
RMS = 0.024          # between the other mood tracks (0.015-0.041)
SOFTEN_HZ = 1800.0   # above this the level falls away gently
SEED = 11


def load(path):
    raw = open(path, "rb").read()
    at, fmt, data = 12, None, None
    while at + 8 <= len(raw):
        tag, size = raw[at:at + 4], struct.unpack("<I", raw[at + 4:at + 8])[0]
        if tag == b"fmt ":
            fmt = struct.unpack("<HHIIHH", raw[at + 8:at + 24])
        if tag == b"data":
            data = raw[at + 8:at + 8 + size]
        at += 8 + size + (size & 1)
    channels, rate, bits = fmt[1], fmt[2], fmt[5]
    width = bits // 8
    b = np.frombuffer(data[:len(data) // width * width], dtype=np.uint8).reshape(-1, width).astype(np.int64)
    v = sum(b[:, i] << (8 * i) for i in range(width))
    v = np.where(v >= 1 << (bits - 1), v - (1 << bits), v) / float(1 << (bits - 1))
    return v[:len(v) // channels * channels].reshape(-1, channels), rate


def resample(x, rate):
    n = int(round(len(x) * SR / rate))
    return np.fft.irfft(np.fft.rfft(x, axis=0), n, axis=0) * (n / len(x))


def periodic(x, fade_s=1.0):
    """The tail crossfaded into the head, so the recording can be read round and round."""
    f = int(fade_s * SR)
    w = np.linspace(0.0, np.pi / 2, f)[:, None]
    out = x[:-f].copy()
    out[:f] = x[:f] * np.sin(w) + x[-f:] * np.cos(w)
    return out


def main(src_path, out_path):
    x, rate = load(src_path)
    src = periodic(resample(x, rate))
    rng = np.random.default_rng(SEED)
    length, hop = int(GRAIN_S * SR), int(HOP_S * SR)
    total = hop * GRAINS
    out = np.zeros((total, src.shape[1]))
    window = np.sin(np.linspace(0.0, np.pi, length))[:, None]   # overlapping halves add up to equal power
    offsets = (np.arange(GRAINS) * 0.618 % 1.0) * len(src)      # golden steps: neighbours never start at the same spot
    for g in range(GRAINS):
        at = offsets[g] + np.arange(length) * (RATES[rng.integers(len(RATES))] + rng.uniform(-0.01, 0.01))
        grain = np.stack([np.interp(at, np.arange(len(src)), src[:, c], period=len(src)) for c in range(src.shape[1])], axis=1)
        grain *= 0.04 / max(np.sqrt(np.mean(grain ** 2)), 1e-6)   # the recording fades along its length: even the grains out a little
        out[(g * hop + np.arange(length)) % total] += grain * window
    spectrum = np.fft.rfft(out, axis=0)
    freq = np.fft.rfftfreq(total, 1.0 / SR)
    spectrum *= (1.0 / np.sqrt(1.0 + (freq / SOFTEN_HZ) ** 4))[:, None]
    out = np.fft.irfft(spectrum, total, axis=0)
    out *= RMS / np.sqrt(np.mean(out ** 2))
    with wave.open(out_path, "wb") as w:
        w.setnchannels(out.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(out, -1.0, 1.0) * 32767).astype("<i2").tobytes())
    mono = out.mean(axis=1)
    per_s = [float(np.sqrt(np.mean(mono[i:i + SR] ** 2))) for i in range(0, total - SR, SR)]
    print("%.1f s, peak %.3f, level per second %.3f-%.3f, seam step %.4f" % (
        total / SR, np.abs(out).max(), min(per_s), max(per_s), np.abs(out[0] - out[-1]).max()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
