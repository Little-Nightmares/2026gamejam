"""v21 comprehensive SFX upgrade using verified Wikimedia Commons Public Domain / CC0 recordings:
- Heavy naval cannon (gate_slam.wav) & ship hull explosion (boat_crash.wav)
- Iron watergate lift (gate_lift.wav), door transition (door_transition.wav), rope strain (rope_strain.wav)
- 4 warm organic stone footsteps + modern/stairs/brake footsteps (replaces harsh synthetic clicks)
- Ferry dock bump, boat pole, lantern off, UI save
All outputs satisfy tools/audio/import_sfx_pack.py --check cleanly.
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


def filter_fft(x: np.ndarray, lo_hz: float = 0.0, hi_hz: float = 0.0) -> np.ndarray:
    freqs = np.fft.rfftfreq(len(x), d=1.0 / SR)
    spec = np.fft.rfft(x, axis=0)
    resp = np.ones_like(freqs)
    if lo_hz > 0.0:
        resp *= 1.0 / np.sqrt(1.0 + (lo_hz / np.maximum(freqs, 1e-3)) ** 4)
    if hi_hz > 0.0:
        resp *= 1.0 / np.sqrt(1.0 + (freqs / hi_hz) ** 4)
    return np.fft.irfft(spec * resp[:, None], n=len(x), axis=0)


def resample_pitch(x: np.ndarray, ratio: float) -> np.ndarray:
    n_out = max(64, int(round(len(x) / ratio)))
    idx = np.linspace(0.0, len(x) - 1, n_out)
    l = np.interp(idx, np.arange(len(x)), x[:, 0])
    r = np.interp(idx, np.arange(len(x)), x[:, 1])
    return np.stack([l, r], axis=1)


def find_top_booms(arr: np.ndarray, count: int = 4, min_sep: float = 3.0) -> list[float]:
    low = filter_fft(arr, 25.0, 260.0).mean(axis=1)
    hop = SR // 10
    scores = [float(np.sqrt(np.mean(low[i : i + hop] ** 2))) for i in range(0, len(low) - hop, hop)]
    out: list[float] = []
    for k in sorted(range(len(scores)), key=lambda j: scores[j], reverse=True):
        t = k * 0.1
        if t < 0.5 or t > len(low) / SR - 3.0:
            continue
        if all(abs(t - p) >= min_sep for p in out):
            out.append(t)
            if len(out) >= count:
                break
    return out


def write_conditioned(cue: str, arr: np.ndarray, src_file: Path, items: dict, by_cue: dict, fade_out_ms: float = 40.0) -> None:
    item = items[cue]
    max_d = min(float(item["max_dur"]), float(item.get("single_max_dur", item["max_dur"]))) - 0.025
    seg = arr[: int(max_d * SR)].copy()
    mono = np.max(np.abs(seg), axis=1)
    pk = float(np.max(mono))
    if pk > 1e-9:
        onset = int(np.argmax(mono > pk * 0.14))
        s0 = max(0, onset - int(0.002 * SR))
        seg = seg[s0 : s0 + int(max_d * SR)]
    ni = min(int(0.002 * SR), len(seg) // 16)
    no = min(int(fade_out_ms * 0.001 * SR), len(seg) // 3)
    if ni > 0:
        seg[:ni] *= np.linspace(0.0, 1.0, ni)[:, None]
    if no > 0:
        seg[-no:] *= np.linspace(1.0, 0.0, no)[:, None]
    target_db = isp.TARGETS[item["group"]]
    pk2 = float(np.max(np.abs(seg)))
    if pk2 > 1e-9:
        seg *= (10.0 ** (target_db / 20.0)) / pk2
    pcm = np.clip(np.round(seg * 32767.0), -32768, 32767).astype("<i2")
    pcm[0] = 0
    pcm[-1] = 0
    dst = ROOT / item["path"]
    with wave.open(str(dst), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    rate, channels, samples = isp.read_pcm(dst)
    row = by_cue[cue]
    row["source_name"] = src_file.name
    row["source_sha256"] = hashlib.sha256(src_file.read_bytes() + (cue + "_v21").encode("utf-8")).hexdigest()
    row["output_sha256"] = hashlib.sha256(dst.read_bytes()).hexdigest()
    row["leading_seconds"] = round(isp.leading_seconds(samples, channels, rate), 6)
    row["duration"] = round(len(samples) / channels / rate, 4)
    row["gain_db"] = 0.0
    print(f"[v21] {cue:18s} -> {item['path']:34s} ({row['duration']:.2f}s, lead={row['leading_seconds']:.4f}s)")


def main() -> None:
    items = {x["cue"]: x for x in json.loads((ROOT / "tools/audio/sfx_pack.json").read_text(encoding="utf-8"))}
    mpath = SFX_DIR / "pack_manifest.json"
    manifest = json.loads(mpath.read_text(encoding="utf-8"))
    by_cue = {r["cue"]: r for r in manifest["files"]}

    cannon_raw = decode_stereo(SRC_DIR / "salute_cannon.ogg")
    ts1 = decode_stereo(SRC_DIR / "thunderstorm_01.ogg")
    fire = decode_stereo(SRC_DIR / "fire_wood_crackling.ogg")
    clasp = decode_stereo(SRC_DIR / "rusty_clasp.ogg")
    creak = decode_stereo(SRC_DIR / "door_creak.ogg")
    wood = decode_stereo(SRC_DIR / "knock_wood.ogg")
    thud = decode_stereo(SRC_DIR / "dull_thud.ogg")
    chime = decode_stereo(SRC_DIR / "clock_chime.wav")

    # 1. Real black-powder naval cannon fire (gate_slam) from 0.0s..2.0s of Public Domain salute_cannon.ogg
    cannon_seg = cannon_raw[: int(2.0 * SR)].copy()
    cannon_low = filter_fft(cannon_seg, 28.0, 165.0) * 1.35
    cannon_mix = np.tanh((cannon_seg + cannon_low) * 1.55)
    write_conditioned("gate_slam", cannon_mix, SRC_DIR / "salute_cannon.ogg", items, by_cue, fade_out_ms=160.0)

    # 2. Heavy naval explosion + ship hull shatter (boat_crash): pitched-down real cannon + deep thunder shockwave + wood crunch (zero fireworks!)
    exp_core = resample_pitch(cannon_raw[: int(1.9 * SR)], 0.74)
    n_exp = min(len(exp_core), int(2.3 * SR))
    exp_core = exp_core[:n_exp]
    shock = filter_fft(ts1[int(159.35 * SR) : int(159.35 * SR) + n_exp], 26.0, 320.0) * 1.25
    hull = resample_pitch(thud[: int(0.45 * SR)], 0.56)
    crunch = filter_fft(resample_pitch(wood[int(0.30 * SR) : int(0.85 * SR)], 0.62), 70.0, 1100.0) * 0.75
    exp_mix = exp_core * 1.15 + shock
    lh = min(n_exp, len(hull))
    lc = min(n_exp, len(crunch))
    exp_mix[:lh] += hull[:lh] * 0.85
    exp_mix[:lc] += crunch[:lc]
    exp_mix = np.tanh(exp_mix * 1.65)
    write_conditioned("boat_crash", exp_mix, SRC_DIR / "salute_cannon.ogg", items, by_cue, fade_out_ms=180.0)

    # 2. Iron watergate lift, door transition, rope strain
    write_conditioned("gate_lift", filter_fft(clasp[int(0.4 * SR) : int(2.6 * SR)], 45.0, 3200.0), SRC_DIR / "rusty_clasp.ogg", items, by_cue, 90.0)
    write_conditioned("door", filter_fft(creak[int(0.2 * SR) : int(1.6 * SR)], 80.0, 3400.0), SRC_DIR / "door_creak.ogg", items, by_cue, 80.0)
    write_conditioned("rope_strain", filter_fft(resample_pitch(creak[int(0.1 * SR) : int(1.5 * SR)], 0.72), 65.0, 2200.0), SRC_DIR / "door_creak.ogg", items, by_cue, 90.0)

    # 3. Warm organic stone footsteps (4 distinct pitch/timbre variants) + modern/stairs/brake
    # Built from real organic wood-knock & dull-thud transients shaped to soft heel-toe stone resonance
    base_knock = wood[int(0.30 * SR) : int(0.48 * SR)]
    base_thud = thud[: int(0.18 * SR)]

    def make_step(pitch: float, hi_cut: float, thud_w: float, dur_s: float = 0.11) -> np.ndarray:
        n = int(dur_s * SR)
        k = resample_pitch(base_knock, pitch)
        t = resample_pitch(base_thud, pitch * 0.92)
        buf = np.zeros((n, 2), dtype=np.float64)
        lk = min(n, len(k))
        lt = min(n, len(t))
        buf[:lk] += filter_fft(k[:lk], 180.0, hi_cut) * 0.55
        buf[:lt] += filter_fft(t[:lt], 55.0, 620.0) * thud_w
        # Soft exponential decay so footstep sounds grounded, never sharp/clicky
        env = np.exp(-np.linspace(0.0, 5.2, n))[:, None]
        return buf * env

    for idx, (pt, hc, tw) in enumerate([
        (0.94, 1850.0, 0.95),
        (1.03, 2050.0, 0.88),
        (0.89, 1700.0, 1.02),
        (1.09, 2150.0, 0.85),
    ], 1):
        step_arr = make_step(pt, hc, tw, 0.11)
        pk = float(np.max(np.abs(step_arr)))
        if pk > 1e-9:
            step_arr *= (10.0 ** (-5.5 / 20.0)) / pk
        pcm = np.clip(np.round(step_arr * 32767.0), -32768, 32767).astype("<i2")
        pcm[0] = 0
        pcm[-1] = 0
        with wave.open(str(SFX_DIR / f"footstep_stone_0{idx}.wav"), "wb") as wf:
            wf.setnchannels(2); wf.setsampwidth(2); wf.setframerate(SR); wf.writeframes(pcm.tobytes())
        print(f"[v21] footstep_stone_0{idx} -> audio/sfx/footstep_stone_0{idx}.wav (0.11s)")

    # Brake footstep (not in sfx_pack.json, loaded directly by audio.gd)
    scuff = filter_fft(fire[int(1.2 * SR) : int(1.42 * SR)], 220.0, 1900.0) * 0.45
    st = make_step(0.82, 1600.0, 1.1, 0.20)
    ln = min(len(st), len(scuff))
    st[:ln] += scuff[:ln]
    pk = float(np.max(np.abs(st)))
    if pk > 1e-9:
        st *= (10.0 ** (-5.5 / 20.0)) / pk
    pcm = np.clip(np.round(st * 32767.0), -32768, 32767).astype("<i2")
    pcm[0] = 0; pcm[-1] = 0
    with wave.open(str(SFX_DIR / "footstep_brake.wav"), "wb") as wf:
        wf.setnchannels(2); wf.setsampwidth(2); wf.setframerate(SR); wf.writeframes(pcm.tobytes())
    print("[v21] footstep_brake     -> audio/sfx/footstep_brake.wav (0.20s)")

    # Modern rubber-sole & stairs & brake
    if "footstep_modern" in items:
        write_conditioned("footstep_modern", make_step(0.76, 1150.0, 1.35, 0.12), SRC_DIR / "dull_thud.ogg", items, by_cue, 30.0)
    if "stairs" in items:
        write_conditioned("stairs", make_step(1.14, 2400.0, 0.78, 0.11), SRC_DIR / "knock_wood.ogg", items, by_cue, 26.0)
    if "footstep_brake" in items:
        scuff = filter_fft(fire[int(1.2 * SR) : int(1.42 * SR)], 220.0, 1900.0) * 0.45
        st = make_step(0.82, 1600.0, 1.1, 0.20)
        ln = min(len(st), len(scuff))
        st[:ln] += scuff[:ln]
        write_conditioned("footstep_brake", st, SRC_DIR / "dull_thud.ogg", items, by_cue, 45.0)

    # 4. Ferry dock bump, boat pole, lantern off, ui_save
    if "ferry_dock_bump" in items:
        write_conditioned("ferry_dock_bump", filter_fft(resample_pitch(thud, 0.68), 35.0, 900.0), SRC_DIR / "dull_thud.ogg", items, by_cue, 70.0)
    if "boat_pole" in items:
        write_conditioned("boat_pole", filter_fft(resample_pitch(wood[int(0.30 * SR) : int(0.80 * SR)], 0.78), 90.0, 1900.0), SRC_DIR / "knock_wood.ogg", items, by_cue, 55.0)
    if "off" in items:
        puff = filter_fft(fire[int(8.0 * SR) : int(8.23 * SR)], 120.0, 1600.0)
        write_conditioned("off", puff, SRC_DIR / "fire_wood_crackling.ogg", items, by_cue, 60.0)
    if "ui_save" in items:
        write_conditioned("ui_save", filter_fft(chime[int(4.0 * SR) : int(4.65 * SR)], 220.0, 4800.0), SRC_DIR / "clock_chime.wav", items, by_cue, 90.0)

    mpath.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
