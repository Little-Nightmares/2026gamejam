"""Synthesize 4 physically distinct stereo thunder layers for Night Watch Bay:
1. thunder_crack_close.wav    (3.2s) - 炸雷: near-field air-snap transient + chest-hitting boom
2. thunder_clap_mid.wav       (4.4s) - 响雷: mid-distance cracking roll + wide bay echo
3. thunder_distant_rumble.wav (5.2s) - 闷雷: far-cloud low-passed sub-rumble (35-150 Hz)
4. thunder_rolling_storm.wav  (7.6s) - 持续滚雷: multi-wave reverberant rolling thunder across hills

All outputs are 44.1 kHz 16-bit stereo WAVs with exact zero endpoints and peak <= 0.56
so they satisfy tools/audio/import_sfx_pack.py --check cleanly.
"""

from __future__ import annotations

import math
import wave
from pathlib import Path

import numpy as np

SR = 44100
SFX_DIR = Path(__file__).resolve().parents[2] / "audio" / "sfx"


def biquad_lowpass(x: np.ndarray, cutoff_hz: float, sr: int = SR) -> np.ndarray:
    """Fast 2nd-order Butterworth-ish lowpass via FFT for crisp offline synthesis."""
    freqs = np.fft.rfftfreq(len(x), d=1.0 / sr)
    spec = np.fft.rfft(x, axis=0)
    resp = 1.0 / np.sqrt(1.0 + (freqs / max(cutoff_hz, 1.0)) ** 4)
    return np.fft.irfft(spec * resp[:, None], n=len(x), axis=0)


def biquad_bandpass(x: np.ndarray, lo_hz: float, hi_hz: float, sr: int = SR) -> np.ndarray:
    freqs = np.fft.rfftfreq(len(x), d=1.0 / sr)
    spec = np.fft.rfft(x, axis=0)
    hp = 1.0 / np.sqrt(1.0 + (lo_hz / np.maximum(freqs, 1e-3)) ** 4)
    lp = 1.0 / np.sqrt(1.0 + (freqs / max(hi_hz, 1.0)) ** 4)
    return np.fft.irfft(spec * (hp * lp)[:, None], n=len(x), axis=0)


def stereo_noise(rng: np.random.Generator, n: int, width: float = 0.65) -> np.ndarray:
    c = rng.standard_normal(n)
    l = rng.standard_normal(n)
    r = rng.standard_normal(n)
    return np.stack([c * (1.0 - width) + l * width, c * (1.0 - width) + r * width], axis=1)


def add_burst(buf: np.ndarray, t0: float, dur: float, lo: float, hi: float, gain: float, attack: float, rng: np.random.Generator, pan: float = 0.0) -> None:
    i0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - i0)
    if n <= 16:
        return
    t = np.linspace(0.0, n / SR, n, endpoint=False)
    env = (1.0 - np.exp(-t / max(attack, 0.002))) * np.exp(-t / max(dur * 0.32, 0.05))
    raw = stereo_noise(rng, n, 0.55)
    shaped = biquad_bandpass(raw, lo, hi) * env[:, None]
    pan_l = math.cos((pan + 1.0) * math.pi * 0.25)
    pan_r = math.sin((pan + 1.0) * math.pi * 0.25)
    buf[i0 : i0 + n, 0] += shaped[:, 0] * gain * pan_l
    buf[i0 : i0 + n, 1] += shaped[:, 1] * gain * pan_r


def finalize_and_write(path: Path, stereo: np.ndarray, peak_target: float = 0.56) -> None:
    # Gentle fade-in (3 ms) and fade-out (220 ms) + exact zero endpoints
    n = len(stereo)
    n_in = min(int(0.003 * SR), n // 16)
    n_out = min(int(0.22 * SR), n // 4)
    out = stereo.copy()
    out[:n_in] *= np.linspace(0.0, 1.0, n_in)[:, None]
    out[-n_out:] *= np.linspace(1.0, 0.0, n_out)[:, None]
    # Soft saturation for warm analog thunder density
    pk = float(np.max(np.abs(out)))
    if pk > 1e-9:
        out = np.tanh((out / pk) * 2.8) / math.tanh(2.8) * peak_target
    pcm = np.clip(np.round(out * 32767.0), -32768, 32767).astype("<i2")
    pcm[0] = 0
    pcm[-1] = 0
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    rms = 20.0 * math.log10(max(float(np.sqrt(np.mean((pcm / 32768.0) ** 2))), 1e-12))
    print(f"{path.name:30s} dur={n / SR:4.2f}s  RMS={rms:6.1f} dBFS  max={float(np.max(np.abs(pcm)) / 32768.0):.4f}")


def make_crack_close() -> np.ndarray:
    """炸雷: sharp air-tear crack + massive chest-thumping shockwave + short fierce roll."""
    rng = np.random.default_rng(101)
    n = int(3.6 * SR)
    buf = np.zeros((n, 2), dtype=np.float64)
    # 1) Initial supersonic air-crack (bright, dry, zero electronic buzz)
    add_burst(buf, 0.00, 0.24, 650, 4200, 2.2, 0.003, rng, -0.08)
    add_burst(buf, 0.02, 0.42, 180, 1400, 2.6, 0.006, rng, 0.06)
    # 2) Massive sub-bass boom
    add_burst(buf, 0.01, 2.40, 26, 130, 4.2, 0.012, rng, 0.0)
    # 3) Secondary restrike crack & echoing roll
    add_burst(buf, 0.16, 0.55, 320, 2100, 1.4, 0.008, rng, 0.18)
    add_burst(buf, 0.35, 2.60, 35, 240, 2.4, 0.08, rng, -0.22)
    add_burst(buf, 0.95, 2.10, 30, 160, 1.5, 0.14, rng, 0.28)
    return buf


def make_clap_mid() -> np.ndarray:
    """响雷: classic resonant thunderclap across the bay with wide stereo reverberation."""
    rng = np.random.default_rng(202)
    n = int(4.4 * SR)
    buf = np.zeros((n, 2), dtype=np.float64)
    add_burst(buf, 0.00, 0.55, 260, 1650, 1.7, 0.018, rng, -0.20)
    add_burst(buf, 0.04, 1.60, 40, 260, 3.0, 0.035, rng, -0.10)
    add_burst(buf, 0.38, 1.20, 160, 880, 1.5, 0.045, rng, 0.24)
    add_burst(buf, 0.65, 2.80, 32, 185, 2.6, 0.12, rng, 0.12)
    add_burst(buf, 1.55, 2.70, 28, 145, 1.8, 0.22, rng, -0.28)
    return buf


def make_distant_rumble() -> np.ndarray:
    """闷雷: distant deep cloud-internal low-frequency rumble, no harsh highs."""
    rng = np.random.default_rng(303)
    n = int(4.8 * SR)
    buf = np.zeros((n, 2), dtype=np.float64)
    add_burst(buf, 0.05, 2.80, 28, 130, 2.4, 0.28, rng, -0.35)
    add_burst(buf, 0.85, 3.40, 24, 115, 2.8, 0.38, rng, 0.15)
    add_burst(buf, 1.95, 3.10, 26, 105, 2.0, 0.42, rng, 0.38)
    return biquad_lowpass(buf, 220.0)


def make_rolling_storm() -> np.ndarray:
    """持续滚雷: 7.6s multi-wave rolling thunder echoing back and forth across sea & hills."""
    rng = np.random.default_rng(404)
    n = int(7.6 * SR)
    buf = np.zeros((n, 2), dtype=np.float64)
    waves = [
        (0.05, 2.4, 38, 340, 1.9, 0.12, -0.40),
        (0.75, 2.6, 65, 580, 1.7, 0.09, -0.10),
        (1.45, 3.2, 30, 220, 2.8, 0.18, 0.30),
        (2.35, 2.9, 55, 420, 2.1, 0.11, -0.25),
        (3.30, 3.6, 26, 175, 2.6, 0.24, 0.42),
        (4.55, 2.9, 24, 135, 1.8, 0.30, -0.18),
    ]
    for t0, dur, lo, hi, gain, att, pan in waves:
        add_burst(buf, t0, dur, lo, hi, gain, att, rng, pan)
    return biquad_lowpass(buf, 680.0)


def main() -> None:
    finalize_and_write(SFX_DIR / "thunder_crack_close.wav", make_crack_close(), 0.56)
    finalize_and_write(SFX_DIR / "thunder_clap_mid.wav", make_clap_mid(), 0.56)
    finalize_and_write(SFX_DIR / "thunder_distant_rumble.wav", make_distant_rumble(), 0.54)
    finalize_and_write(SFX_DIR / "thunder_rolling_storm.wav", make_rolling_storm(), 0.55)


if __name__ == "__main__":
    main()
