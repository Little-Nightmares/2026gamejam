#!/usr/bin/env python3
"""Rebuild audio/sfx/rain_storm_loop.wav as a seamless 12.00s natural rain loop
from the verified Public Domain Wikimedia Commons field recording thunderstorm_01_44k.wav.
"""
from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / ".runtime" / "audio" / "cc0_sources" / "thunderstorm_01_44k.wav"
OUT = ROOT / "audio" / "sfx" / "rain_storm_loop.wav"

SR = 44100
TARGET_SEC = 12.0
XFADE_SEC = 2.0
START_SEC = 98.0


def biquad_filter(x: np.ndarray, b: np.ndarray, a: np.ndarray) -> np.ndarray:
    """Simple direct-form II transposed biquad along axis 0 (stereo-safe)."""
    y = np.zeros_like(x, dtype=np.float64)
    z1 = np.zeros(x.shape[1], dtype=np.float64)
    z2 = np.zeros(x.shape[1], dtype=np.float64)
    b0, b1, b2 = b / a[0]
    a1, a2 = a[1] / a[0], a[2] / a[0]
    for i in range(x.shape[0]):
        xi = x[i]
        yi = b0 * xi + z1
        z1 = b1 * xi - a1 * yi + z2
        z2 = b2 * xi - a2 * yi
        y[i] = yi
    return y


def lowpass_coeffs(fc: float, sr: float, q: float = 0.7071):
    w0 = 2.0 * np.pi * fc / sr
    alpha = np.sin(w0) / (2.0 * q)
    c = np.cos(w0)
    b = np.array([(1 - c) / 2, 1 - c, (1 - c) / 2], dtype=np.float64)
    a = np.array([1 + alpha, -2 * c, 1 - alpha], dtype=np.float64)
    return b, a


def highpass_coeffs(fc: float, sr: float, q: float = 0.7071):
    w0 = 2.0 * np.pi * fc / sr
    alpha = np.sin(w0) / (2.0 * q)
    c = np.cos(w0)
    b = np.array([(1 + c) / 2, -(1 + c), (1 + c) / 2], dtype=np.float64)
    a = np.array([1 + alpha, -2 * c, 1 - alpha], dtype=np.float64)
    return b, a


def main() -> None:
    with wave.open(str(SRC), "rb") as w:
        sr = w.getframerate()
        ch = w.getnchannels()
        n = w.getnframes()
        raw = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float64) / 32768.0
    assert sr == SR, f"Expected {SR}Hz, got {sr}"
    if ch == 2:
        data = raw.reshape(-1, 2)
    else:
        data = np.stack([raw, raw], axis=1)

    n_target = int(round(TARGET_SEC * SR))
    n_xfade = int(round(XFADE_SEC * SR))
    i0 = int(round(START_SEC * SR))
    # Take TARGET_SEC + XFADE_SEC so we can overlap-add tail into head for a seamless loop
    seg = data[i0 : i0 + n_target + n_xfade].copy()
    assert seg.shape[0] == n_target + n_xfade

    # Warm natural rain EQ: gentle HPF 125 Hz (remove sub-rumble) + gentle LPF 4400 Hz (remove harsh fizz)
    b_hp, a_hp = highpass_coeffs(125.0, SR)
    b_lp, a_lp = lowpass_coeffs(4400.0, SR)
    seg = biquad_filter(seg, b_hp, a_hp)
    seg = biquad_filter(seg, b_lp, a_lp)

    # Equal-power seamless loop crossfade
    head = seg[:n_target].copy()
    tail = seg[n_target : n_target + n_xfade].copy()
    t = np.linspace(0.0, 1.0, n_xfade, endpoint=False)[:, None]
    fade_in = np.sin(t * (np.pi * 0.5))
    fade_out = np.cos(t * (np.pi * 0.5))
    head[:n_xfade] = head[:n_xfade] * fade_in + tail * fade_out

    # Normalize to -18.5 dBFS RMS, soft-limit peak <= 0.52 (check requires 0.01 < max < 0.6)
    rms = np.sqrt(np.mean(head ** 2) + 1e-12)
    target_rms = 10.0 ** (-18.5 / 20.0)
    head *= target_rms / rms
    peak = float(np.max(np.abs(head)))
    if peak > 0.52:
        head = np.tanh(head / 0.52) * 0.52

    # Tiny 4ms cosine micro-taper on boundary to guarantee exact zero endpoints without any audible dip
    edge = int(0.004 * SR)
    ramp = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, edge))[:, None]
    head[:edge] *= ramp
    head[-edge:] *= ramp[::-1]
    head[0] = 0.0
    head[-1] = 0.0

    pcm = np.clip(np.round(head * 32767.0), -32768, 32767).astype(np.int16)
    with wave.open(str(OUT), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())

    final_rms = 20.0 * np.log10(np.sqrt(np.mean((pcm / 32768.0) ** 2)) + 1e-12)
    final_peak = float(np.max(np.abs(pcm / 32768.0)))
    print(f"Wrote {OUT}: {len(pcm)/SR:.2f}s, rms={final_rms:.1f} dBFS, peak={final_peak:.3f}, ends=({pcm[0].tolist()}, {pcm[-1].tolist()})")


if __name__ == "__main__":
    main()
