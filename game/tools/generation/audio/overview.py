"""Waveform + log-frequency spectrogram overview PNGs (numpy + Pillow) for sanity checks."""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from .synth import SR


def _spectrogram(m, width, height, fmin=60.0, fmax=8000.0, nfft=4096):
    hop = max(1, (len(m) - nfft) // width)
    win = np.hanning(nfft)
    cols = []
    freqs = np.fft.rfftfreq(nfft, 1 / SR)
    edges = np.geomspace(fmin, fmax, height + 1)
    bins = np.searchsorted(freqs, edges)
    for i in range(width):
        s = i * hop
        seg = m[s: s + nfft]
        if len(seg) < nfft:
            seg = np.pad(seg, (0, nfft - len(seg)))
        mag = np.abs(np.fft.rfft(seg * win))
        col = np.array([mag[bins[j]: max(bins[j + 1], bins[j] + 1)].max() for j in range(height)])
        cols.append(col)
    S = 20 * np.log10(np.array(cols).T + 1e-9)
    top = np.percentile(S, 99.7)
    S = np.clip((S - (top - 60)) / 60, 0, 1)
    return S[::-1]


def _colormap(v):
    r = np.clip(1.5 * v, 0, 1)
    g = np.clip(1.5 * v - 0.4, 0, 1)
    b = np.clip(np.where(v < 0.5, v * 1.6, 1.6 - 1.6 * v), 0, 1)
    return (np.stack([r, g, b], -1) * 255).astype(np.uint8)


def render_overview(tracks, path, width=1400, spec_h=220, wave_h=70, beat_marks=None):
    """tracks: list of (name, stereo array, seconds_per_bar or None)."""
    rows = []
    for name, x, bar_s in tracks:
        m = x.mean(axis=0) if x.ndim == 2 else x
        S = _spectrogram(m, width, spec_h)
        img = Image.fromarray(_colormap(S))
        wave_img = Image.new("RGB", (width, wave_h), (18, 18, 28))
        d = ImageDraw.Draw(wave_img)
        k = len(m) // width
        for i in range(width):
            seg = m[i * k: (i + 1) * k]
            if len(seg) == 0:
                continue
            hi, lo = seg.max(), seg.min()
            y0 = int(wave_h / 2 - hi * wave_h / 2)
            y1 = int(wave_h / 2 - lo * wave_h / 2)
            d.line([(i, y0), (i, y1)], fill=(120, 200, 255))
        row = Image.new("RGB", (width, spec_h + wave_h + 18), (0, 0, 0))
        row.paste(wave_img, (0, 18))
        row.paste(img, (0, 18 + wave_h))
        dr = ImageDraw.Draw(row)
        dr.text((4, 2), f"{name}  ({len(m) / SR:.1f}s)", fill=(255, 255, 255))
        if bar_s:
            nb = int(len(m) / SR / bar_s)
            for b in range(0, nb + 1, 4):
                xpix = int(b * bar_s * SR / len(m) * width)
                dr.line([(xpix, 18), (xpix, 18 + wave_h)], fill=(255, 80, 80) if b % 8 == 0 else (90, 90, 90))
        rows.append(row)
    H = sum(r.height for r in rows)
    out = Image.new("RGB", (width, H))
    y = 0
    for r in rows:
        out.paste(r, (0, y))
        y += r.height
    out.save(path)
