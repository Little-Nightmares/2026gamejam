"""Slice teammate's 60s original cinematic crisis theme into 4 ready-to-use Godot WAV assets.

Outputs:
  1. audio/bgm/teammate_crisis_full.wav        (Full 60s original for trailer / title intro)
  2. audio/bgm/teammate_suspense_loop.wav      (0.00s-18.40s ticking suspense seamless loop)
  3. audio/bgm/teammate_boss_climax_loop.wav   (18.50s-54.30s orchestral boss climax seamless loop)
  4. audio/sfx/teammate_impact_stinger.wav     (54.45s-59.50s cinematic impact hit stinger)
"""

from __future__ import annotations

import argparse
import math
import shutil
import wave
from pathlib import Path

import numpy as np

SR = 44100
REPO_ROOT = Path(__file__).resolve().parents[2]


def read_wav_stereo(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path), "rb") as wf:
        sr = wf.getframerate()
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        assert sw == 2, f"Expected 16-bit PCM WAV, got {sw * 8}-bit"
        raw = wf.readframes(wf.getnframes())
    data = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    if ch == 1:
        data = np.stack([data, data], axis=1)
    else:
        data = data.reshape(-1, ch)[:, :2]
    return data, sr


def write_wav_stereo(path: Path, stereo: np.ndarray, sr: int = SR) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.round(stereo * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def normalize_rms(stereo: np.ndarray, target_db: float, max_peak_db: float = -1.5) -> np.ndarray:
    out = stereo.copy()
    rms = float(np.sqrt(np.mean(out ** 2)))
    if rms > 1e-12:
        out *= (10.0 ** (target_db / 20.0)) / rms
    peak = float(np.max(np.abs(out)))
    max_peak = 10.0 ** (max_peak_db / 20.0)
    if peak > max_peak:
        out *= max_peak / peak
    return out


def make_loop(seg: np.ndarray, sr: int, fade_sec: float) -> np.ndarray:
    n = len(seg)
    n_fade = min(int(round(fade_sec * sr)), n // 4)
    body_len = n - n_fade
    out = seg[:body_len].copy()
    theta = np.linspace(0.0, 0.5 * math.pi, n_fade, endpoint=False)[:, None]
    out[:n_fade] = seg[:n_fade] * np.sin(theta) + seg[body_len : body_len + n_fade] * np.cos(theta)
    return out


def make_stinger(seg: np.ndarray, sr: int, fade_in_ms: float = 12.0, fade_out_ms: float = 120.0) -> np.ndarray:
    out = seg.copy()
    n_in = min(int(round(fade_in_ms * 0.001 * sr)), len(out) // 8)
    n_out = min(int(round(fade_out_ms * 0.001 * sr)), len(out) // 4)
    if n_in > 0:
        out[:n_in] *= np.linspace(0.0, 1.0, n_in)[:, None]
    if n_out > 0:
        out[-n_out:] *= np.linspace(1.0, 0.0, n_out)[:, None]
    return out


def build_slices(src: Path) -> None:
    stereo, sr = read_wav_stereo(src)
    assert sr == SR, f"Expected {SR} Hz WAV, got {sr} Hz"

    bgm_dir = REPO_ROOT / "audio" / "bgm"
    sfx_dir = REPO_ROOT / "audio" / "sfx"
    bgm_dir.mkdir(parents=True, exist_ok=True)
    sfx_dir.mkdir(parents=True, exist_ok=True)

    # 1. Full original
    full_dst = bgm_dir / "teammate_crisis_full.wav"
    if src.resolve() != full_dst.resolve():
        shutil.copy2(src, full_dst)

    # 2. Suspense ticking loop (0.00s -> 18.40s, 1.6s equal-power crossfade)
    susp_seg = stereo[int(0.00 * sr) : int(18.40 * sr)]
    susp_loop = normalize_rms(make_loop(susp_seg, sr, fade_sec=1.6), target_db=-18.0)
    susp_dst = bgm_dir / "teammate_suspense_loop.wav"
    write_wav_stereo(susp_dst, susp_loop, sr)

    # 3. Boss climax orchestral loop (18.50s -> 54.30s, 2.0s equal-power crossfade)
    boss_seg = stereo[int(18.50 * sr) : int(54.30 * sr)]
    boss_loop = normalize_rms(make_loop(boss_seg, sr, fade_sec=2.0), target_db=-15.5)
    boss_dst = bgm_dir / "teammate_boss_climax_loop.wav"
    write_wav_stereo(boss_dst, boss_loop, sr)

    # 4. Impact stinger (54.45s -> 59.50s)
    sting_seg = stereo[int(54.45 * sr) : int(59.50 * sr)]
    sting_out = normalize_rms(make_stinger(sting_seg, sr), target_db=-13.5, max_peak_db=-1.0)
    sting_dst = sfx_dir / "teammate_impact_stinger.wav"
    write_wav_stereo(sting_dst, sting_out, sr)

    for label, p, arr in [
        ("full", full_dst, stereo),
        ("suspense_loop", susp_dst, susp_loop),
        ("boss_climax_loop", boss_dst, boss_loop),
        ("impact_stinger", sting_dst, sting_out),
    ]:
        dur = len(arr) / sr
        rms = 20.0 * math.log10(max(float(np.sqrt(np.mean(arr ** 2))), 1e-12))
        seam = float(np.max(np.abs(arr[0] - arr[-1])))
        print(f"[{label:16s}] {p.relative_to(REPO_ROOT)} | {dur:5.2f}s | RMS {rms:6.2f} dBFS | seam {seam:.5f}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--src",
        type=Path,
        default=REPO_ROOT / "audio" / "bgm" / "teammate_crisis_full.wav",
        help="Path to the teammate's 60s original WAV file",
    )
    args = parser.parse_args()
    build_slices(args.src)


if __name__ == "__main__":
    main()
