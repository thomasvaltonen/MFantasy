"""Cuts overlong source recordings into single short effects (originals in assets/_source/used/sfx/).
11.12.2026: roar_1 was 245 s of repeated roars and drip_1 23 s of six drips. Run: python tools/audio/trim_long_sfx.py"""
import struct, wave
import numpy as np

SRC = "assets/_source/used/sfx/"
OUT = "assets/audio/sfx/"
# target file: (source file, start s, end s, fade out s)
CUTS = {
    "roar_1_cc0.wav": ("roar_1_cc0.wav", 0.0, 2.6, 0.6),
    "growl_medium_1_cc0.wav": ("growl_medium_1_cc0.wav", 0.0, 1.05, 0.15),
    "drip_1_by.wav": ("drip_1_by.wav", 0.9, 2.0, 0.2),
    "drip_2_by.wav": ("drip_1_by.wav", 13.55, 14.35, 0.15),
    "drip_3_by.wav": ("drip_1_by.wav", 9.65, 10.25, 0.12),
}


def read(path):
    b = open(path, "rb").read()
    i, fmt, data = 12, None, None
    while i < len(b) - 8:
        cid, size = b[i:i + 4], struct.unpack("<I", b[i + 4:i + 8])[0]
        if cid == b"fmt ":
            fmt = struct.unpack("<HHIIHH", b[i + 8:i + 24])
        if cid == b"data":
            data = b[i + 8:i + 8 + size]
        i += 8 + size + (size & 1)
    _, ch, rate, _, _, bits = fmt
    if bits == 16:
        x = np.frombuffer(data, "<i2").astype(np.float64) / 32768.0
    elif bits == 24:
        r = np.frombuffer(data, np.uint8).reshape(-1, 3).astype(np.int32)
        v = r[:, 0] | (r[:, 1] << 8) | (r[:, 2] << 16)
        x = np.where(v >= 1 << 23, v - (1 << 24), v).astype(np.float64) / (1 << 23)
    else:   # 32-bit float
        x = np.frombuffer(data, "<f4").astype(np.float64)
    return x.reshape(-1, ch).mean(axis=1), rate


for name, (src, start, end, fade) in CUTS.items():
    x, rate = read(SRC + src)
    part = x[int(start * rate):int(end * rate)].copy()
    head, tail = int(0.005 * rate), int(fade * rate)
    part[:head] *= np.linspace(0.0, 1.0, head)
    part[-tail:] *= np.linspace(1.0, 0.0, tail)
    with wave.open(OUT + name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes((np.clip(part, -1.0, 1.0) * 32767).astype("<i2").tobytes())
    print(name, round(len(part) / rate, 2), "s")
