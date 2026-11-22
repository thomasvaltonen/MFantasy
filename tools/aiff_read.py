"""Pieni AIFF/AIFC-lukija (PCM; Python 3.13:ssa ei ole aifc-moduulia). read_aiff(polku) -> (mono float32 -numpy, näytetaajuus)."""
import struct
import numpy as np


def _ext80(b):
    expon, hi, lo = struct.unpack(">HII", b)
    sign = -1 if expon & 0x8000 else 1
    expon &= 0x7FFF
    return sign * (hi * 2.0 ** (expon - 16383 - 31) + lo * 2.0 ** (expon - 16383 - 63))


def read_aiff(path):
    d = open(path, "rb").read()
    assert d[:4] == b"FORM", "ei AIFF"
    kind = d[8:12]
    pos = 12
    ch = bits = 0
    sr = 44100.0
    little = False
    ssnd = None
    while pos + 8 <= len(d):
        cid = d[pos:pos + 4]
        size = struct.unpack(">I", d[pos + 4:pos + 8])[0]
        body = d[pos + 8:pos + 8 + size]
        if cid == b"COMM":
            ch, frames, bits = struct.unpack(">hIh", body[:8])
            sr = _ext80(body[8:18])
            if kind == b"AIFC":
                little = body[18:22] == b"sowt"
        elif cid == b"SSND":
            off = struct.unpack(">I", body[:4])[0]
            ssnd = body[8 + off:]
        pos += 8 + size + (size & 1)
    w = bits // 8
    raw = np.frombuffer(ssnd[: len(ssnd) // (w * ch) * (w * ch)], dtype=np.uint8).reshape(-1, w)
    if not little:
        raw = raw[:, ::-1]
    v = np.zeros(len(raw), dtype=np.int64)
    for i in range(w):
        v |= raw[:, i].astype(np.int64) << (8 * i)
    sign = 1 << (bits - 1)
    v = np.where(v >= sign, v - (1 << bits), v).astype(np.float32) / float(sign)
    return v.reshape(-1, ch).mean(axis=1), int(sr)
