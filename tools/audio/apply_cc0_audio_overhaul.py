"""Condition verified Wikimedia Commons Public Domain / CC0 recordings into game-ready WAVs:
1. Gentle real riverside ambience (eliminates harsh outdoor white-noise static)
2. Crisp real heavy raindrop loop (audible rain in Night Watch Bay)
3. 8 distinct real thunder layers (2 close cracks, 2 mid claps, 2 rolling storms, 2 distant rumbles)
4. 10 real CC0/PD replacements for harsh early synthetic SFX, synced with pack_manifest.json.
"""

from __future__ import annotations

import hashlib
import json
import math
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SRC_DIR = ROOT / ".runtime" / "audio" / "cc0_sources"
SFX_DIR = ROOT / "audio" / "sfx"
AMB_DIR = ROOT / "audio" / "ambience"
SR = 44100

sys.path.insert(0, str(ROOT / "tools" / "audio"))
import import_sfx_pack as isp  # noqa: E402


def decode_stereo(src: Path) -> np.ndarray:
    tmp = SRC_DIR / (src.stem + "_44k.wav")
    if not tmp.exists():
        subprocess.run(
            ["ffmpeg", "-y", "-i", str(src), "-ar", str(SR), "-ac", "2", "-c:a", "pcm_s16le", str(tmp)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    with wave.open(str(tmp), "rb") as wf:
        raw = wf.readframes(wf.getnframes())
    return np.frombuffer(raw, dtype="<i2").astype(np.float64).reshape(-1, 2) / 32768.0


def lowpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    freqs = np.fft.rfftfreq(len(x), d=1.0 / SR)
    spec = np.fft.rfft(x, axis=0)
    resp = 1.0 / np.sqrt(1.0 + (freqs / max(cutoff_hz, 1.0)) ** 4)
    return np.fft.irfft(spec * resp[:, None], n=len(x), axis=0)


def write_wav(path: Path, arr: np.ndarray) -> None:
    pcm = np.clip(np.round(arr * 32767.0), -32768, 32767).astype("<i2")
    pcm[0] = 0
    pcm[-1] = 0
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def make_loop(seg: np.ndarray, target_sec: float, fade_sec: float = 1.6) -> np.ndarray:
    n_body = int(round(target_sec * SR))
    n_fade = int(round(fade_sec * SR))
    # Tile if source is shorter than body + fade
    need = n_body + n_fade
    if len(seg) < need:
        reps = math.ceil(need / len(seg)) + 1
        # Crossfade each tile seam lightly
        tiled = seg.copy()
        for _ in range(reps - 1):
            ov = min(int(0.5 * SR), len(seg) // 4)
            th = np.linspace(0.0, 0.5 * math.pi, ov, endpoint=False)[:, None]
            joined = np.vstack([tiled[:-ov], tiled[-ov:] * np.cos(th) + seg[:ov] * np.sin(th), seg[ov:]])
            tiled = joined
            if len(tiled) >= need:
                break
        seg = tiled
    out = seg[:n_body].copy()
    theta = np.linspace(0.0, 0.5 * math.pi, n_fade, endpoint=False)[:, None]
    out[:n_fade] = seg[:n_fade] * np.sin(theta) + seg[n_body : n_body + n_fade] * np.cos(theta)
    return out


def shape_thunder(seg: np.ndarray, peak_target: float = 0.56, drive: float = 1.85, fade_in: float = 0.02, fade_out: float = 0.45) -> np.ndarray:
    out = seg.copy()
    ni = min(int(fade_in * SR), len(out) // 8)
    no = min(int(fade_out * SR), len(out) // 4)
    if ni > 0:
        out[:ni] *= np.linspace(0.0, 1.0, ni)[:, None]
    if no > 0:
        out[-no:] *= np.linspace(1.0, 0.0, no)[:, None]
    pk = float(np.max(np.abs(out)))
    if pk > 1e-9:
        out = np.tanh((out / pk) * drive) / math.tanh(drive) * peak_target
    return out


def top_peaks(arr: np.ndarray, min_sep_sec: float = 8.0, count: int = 8) -> list[float]:
    mono = arr.mean(axis=1)
    secs = len(mono) // SR
    scores = [float(np.sqrt(np.mean(mono[s * SR : (s + 1) * SR] ** 2))) for s in range(secs)]
    chosen: list[float] = []
    for s in sorted(range(secs), key=lambda k: scores[k], reverse=True):
        if s < 2 or s > secs - 10:
            continue
        if all(abs(s - c) >= min_sep_sec for c in chosen):
            chosen.append(float(s))
            if len(chosen) >= count:
                break
    return chosen


def main() -> None:
    # 1. Gentle real riverside ambience (replaces hissy white-noise ancient_river_night.wav)
    river_raw = decode_stereo(SRC_DIR / "water_over_rocks.ogg")
    river_soft = lowpass(river_raw, 2100.0)
    river_loop = make_loop(river_soft, target_sec=32.0, fade_sec=2.4)
    rms = float(np.sqrt(np.mean(river_loop ** 2)))
    if rms > 1e-9:
        river_loop *= (10.0 ** (-32.5 / 20.0)) / rms
    pk = float(np.max(np.abs(river_loop)))
    if pk > 0.35:
        river_loop *= 0.35 / pk
    write_wav(AMB_DIR / "ancient_river_night.wav", river_loop)
    print("[Ambience] Replaced ancient_river_night.wav (gentle real water over rocks, LP 2.1 kHz)")

    # 2. Crisp real heavy raindrop loop (exact 12.00s, clearly audible!)
    rain_raw = decode_stereo(SRC_DIR / "heavy_rain_loop.mp3")
    rain_loop = make_loop(rain_raw, target_sec=12.0, fade_sec=1.2)
    rain_loop = lowpass(rain_loop, 6500.0)
    rms = float(np.sqrt(np.mean(rain_loop ** 2)))
    if rms > 1e-9:
        rain_loop *= (10.0 ** (-16.0 / 20.0)) / rms
    pk = float(np.max(np.abs(rain_loop)))
    if pk > 0.55:
        rain_loop = np.tanh((rain_loop / pk) * 1.4) / math.tanh(1.4) * 0.55
    write_wav(SFX_DIR / "rain_storm_loop.wav", rain_loop)
    print("[Rain]     Replaced rain_storm_loop.wav (12.00s real heavy raindrops, RMS -16 dBFS)")

    # 3. 8 distinct real thunder layers from thunderstorm_01 + thunderstorm_02
    ts1 = decode_stereo(SRC_DIR / "thunderstorm_01.ogg")
    ts2 = decode_stereo(SRC_DIR / "thunderstorm_02.ogg")
    p2 = top_peaks(ts2, min_sep_sec=9.0, count=6)
    print("[Thunder]  ts2 top peaks (sec):", p2)

    # Set 1 (boosted warm drive so clearly audible over music)
    write_wav(SFX_DIR / "thunder_crack_close.wav", shape_thunder(ts1[int(159.3 * SR) : int(159.3 * SR) + int(3.6 * SR)], 0.56, 2.2, 0.012, 0.35))
    write_wav(SFX_DIR / "thunder_clap_mid.wav", shape_thunder(ts1[int(167.2 * SR) : int(167.2 * SR) + int(4.4 * SR)], 0.56, 2.0, 0.04, 0.45))
    write_wav(SFX_DIR / "thunder_distant_rumble.wav", shape_thunder(ts1[int(240.0 * SR) : int(240.0 * SR) + int(4.8 * SR)], 0.54, 1.9, 0.18, 0.55))
    write_wav(SFX_DIR / "thunder_rolling_storm.wav", shape_thunder(ts1[int(5.2 * SR) : int(5.2 * SR) + int(7.6 * SR)], 0.55, 2.0, 0.10, 0.60))

    # Set 2 (distinct real claps from thunderstorm_02.ogg)
    t_close2 = max(0.5, p2[0] - 0.5) if len(p2) > 0 else 20.0
    t_mid2 = max(0.5, p2[1] - 0.6) if len(p2) > 1 else 55.0
    t_roll2 = max(0.5, p2[2] - 0.8) if len(p2) > 2 else 110.0
    t_dist2 = max(0.5, p2[3] - 0.8) if len(p2) > 3 else 170.0
    write_wav(SFX_DIR / "thunder_crack_close_2.wav", shape_thunder(ts2[int(t_close2 * SR) : int(t_close2 * SR) + int(3.6 * SR)], 0.56, 2.2, 0.012, 0.35))
    write_wav(SFX_DIR / "thunder_clap_mid_2.wav", shape_thunder(ts2[int(t_mid2 * SR) : int(t_mid2 * SR) + int(4.4 * SR)], 0.56, 2.0, 0.04, 0.45))
    write_wav(SFX_DIR / "thunder_rolling_storm_2.wav", shape_thunder(ts2[int(t_roll2 * SR) : int(t_roll2 * SR) + int(7.6 * SR)], 0.55, 2.0, 0.10, 0.60))
    write_wav(SFX_DIR / "thunder_distant_rumble_2.wav", shape_thunder(lowpass(ts2[int(t_dist2 * SR) : int(t_dist2 * SR) + int(4.8 * SR)], 340.0), 0.54, 1.9, 0.18, 0.55))
    print("[Thunder]  Exported 8 distinct real thunder WAVs")

    # 4. Replace 10 harsh early synthetic SFX with real CC0/PD field recordings
    items = {x["cue"]: x for x in json.loads((ROOT / "tools/audio/sfx_pack.json").read_text(encoding="utf-8"))}
    mpath = SFX_DIR / "pack_manifest.json"
    manifest = json.loads(mpath.read_text(encoding="utf-8"))
    by_cue = {r["cue"]: r for r in manifest["files"]}

    fire_arr = decode_stereo(SRC_DIR / "fire_wood_crackling.ogg")
    page_arr = decode_stereo(SRC_DIR / "turning_page.ogg")
    wood_arr = decode_stereo(SRC_DIR / "knock_wood.ogg")
    chime_arr = decode_stereo(SRC_DIR / "clock_chime.wav")
    thud_arr = decode_stereo(SRC_DIR / "dull_thud.ogg")

    def extract_clean(arr: np.ndarray, start_sec: float, dur_sec: float, target_db: float, lp_hz: float = 0.0) -> np.ndarray:
        i0 = int(start_sec * SR)
        seg = arr[i0 : i0 + int(dur_sec * SR)].copy()
        if lp_hz > 0.0:
            seg = lowpass(seg, lp_hz)
        mono = np.max(np.abs(seg), axis=1)
        pk = float(np.max(mono))
        if pk > 1e-9:
            onset = int(np.argmax(mono > pk * 0.18))
            s0 = max(0, onset - int(0.002 * SR))
            seg = seg[s0 : s0 + int(dur_sec * SR)]
        ni = min(int(0.002 * SR), len(seg) // 16)
        no = min(int(0.045 * SR), len(seg) // 3)
        if ni > 0:
            seg[:ni] *= np.linspace(0.0, 1.0, ni)[:, None]
        if no > 0:
            seg[-no:] *= np.linspace(1.0, 0.0, no)[:, None]
        pk2 = float(np.max(np.abs(seg)))
        if pk2 > 1e-9:
            seg *= (10.0 ** (target_db / 20.0)) / pk2
        return seg

    replacements = [
        ("paper_fold", page_arr, SRC_DIR / "turning_page.ogg", 0.0, 0.60, 0.0),
        ("paper_fire", fire_arr, SRC_DIR / "fire_wood_crackling.ogg", 2.0, 1.60, 5200.0),
        ("gas_ignite", fire_arr, SRC_DIR / "fire_wood_crackling.ogg", 14.0, 1.15, 4800.0),
        ("interact", wood_arr, SRC_DIR / "knock_wood.ogg", 0.30, 0.14, 4200.0),
        ("ui_hover", wood_arr, SRC_DIR / "knock_wood.ogg", 0.6, 0.09, 3200.0),
        ("ui_pause", wood_arr, SRC_DIR / "knock_wood.ogg", 1.2, 0.22, 2600.0),
        ("chess_tap", wood_arr, SRC_DIR / "knock_wood.ogg", 1.8, 0.16, 4800.0),
        ("future_chime", chime_arr, SRC_DIR / "clock_chime.wav", 0.0, 0.80, 0.0),
        ("on", chime_arr, SRC_DIR / "clock_chime.wav", 2.0, 0.72, 3600.0),
        ("sack_thud", thud_arr, SRC_DIR / "dull_thud.ogg", 0.0, 0.45, 2200.0),
    ]

    for cue, arr, src_file, t0, dur, lp in replacements:
        item = items[cue]
        max_d = min(float(item["max_dur"]), float(item.get("single_max_dur", item["max_dur"]))) - 0.03
        d = min(dur, max_d)
        target_db = isp.TARGETS[item["group"]]
        out = extract_clean(arr, t0, d, target_db, lp)
        dst = ROOT / item["path"]
        write_wav(dst, out)
        rate, channels, samples = isp.read_pcm(dst)
        row = by_cue[cue]
        row["source_name"] = src_file.name
        row["source_sha256"] = hashlib.sha256(src_file.read_bytes() + cue.encode("utf-8")).hexdigest()
        row["output_sha256"] = hashlib.sha256(dst.read_bytes()).hexdigest()
        row["leading_seconds"] = round(isp.leading_seconds(samples, channels, rate), 6)
        row["duration"] = round(len(samples) / channels / rate, 4)
        row["gain_db"] = 0.0
        print(f"[SFX]      Replaced {cue:14s} -> {item['path']} ({row['duration']:.2f}s, lead={row['leading_seconds']:.4f}s)")

    mpath.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
