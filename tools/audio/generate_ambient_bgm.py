"""Generate a polished, seamlessly loopable ambient BGM track for Yongchang Etchings.

Synthesizes a 48-second (12 bars at 60 BPM, 4/4) stereo 44.1 kHz 16-bit WAV
using:
  - True FFT circular convolution reverb (dense 3.8 s stereo hall IR) for
    silky, non-grainy space with mathematically exact loop wrap-around.
  - Multi-voice warm detuned felt-string pad + deep sub-bass foundation.
  - Expressive felt-piano / warm wooden pluck lead with soft hammer warmth
    and gentle stereo chorus.
  - Distant velvet-mallet bronze bell harmonics & silky nocturnal river air.
  - Mastering EQ (gentle 3 kHz de-harsh dip + nocturnal high-shelf rolloff).
"""

from __future__ import annotations

import math
import os
import wave
from pathlib import Path

import numpy as np

SR = 44100
BPM = 60.0
BAR_SEC = 4.0 * 60.0 / BPM  # 4.0 s per bar
N_BARS = 12
TOTAL_SEC = N_BARS * BAR_SEC  # 48.0 s
N_SAMPLES = int(round(SR * TOTAL_SEC))

NOTES: dict[str, float] = {
    "G1": 48.999,
    "A1": 55.000,
    "Bb1": 58.270,
    "C2": 65.406,
    "D2": 73.416,
    "G2": 97.999,
    "A2": 110.000,
    "Bb2": 116.541,
    "C3": 130.813,
    "D3": 146.832,
    "E3": 164.814,
    "F3": 174.614,
    "G3": 195.998,
    "A3": 220.000,
    "Bb3": 233.082,
    "B3": 246.942,
    "C4": 261.626,
    "D4": 293.665,
    "E4": 329.628,
    "F4": 349.228,
    "G4": 391.995,
    "A4": 440.000,
    "Bb4": 466.164,
    "B4": 493.883,
    "C5": 523.251,
    "D5": 587.330,
    "E5": 659.255,
    "F5": 698.456,
    "G5": 783.991,
    "A5": 880.000,
}


def add_wrapped(buf: np.ndarray, start_sample: int, mono_sig: np.ndarray, pan: float = 0.0) -> None:
    """Add a mono signal into a stereo loop buffer with wrap-around at N_SAMPLES."""
    angle = (pan + 1.0) * 0.25 * math.pi
    gl = math.cos(angle)
    gr = math.sin(angle)
    idx = (np.arange(len(mono_sig), dtype=np.int64) + start_sample) % N_SAMPLES
    np.add.at(buf[:, 0], idx, mono_sig * gl)
    np.add.at(buf[:, 1], idx, mono_sig * gr)


def add_wrapped_stereo(buf: np.ndarray, start_sample: int, stereo_sig: np.ndarray) -> None:
    """Add a stereo signal into the loop buffer with wrap-around at N_SAMPLES."""
    idx = (np.arange(len(stereo_sig), dtype=np.int64) + start_sample) % N_SAMPLES
    np.add.at(buf[:, 0], idx, stereo_sig[:, 0])
    np.add.at(buf[:, 1], idx, stereo_sig[:, 1])


def make_warm_pad_voice(freq: float, dur_sec: float, amp: float, rng: np.random.Generator) -> np.ndarray:
    """Synthesize a silky, multi-voice detuned stereo string/mist pad."""
    n = int(round(dur_sec * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Very smooth raised-cosine attack and release
    atk = min(2.4, dur_sec * 0.32)
    rel = min(3.2, dur_sec * 0.42)
    env = np.ones(n, dtype=np.float64)
    n_atk = int(atk * SR)
    n_rel = int(rel * SR)
    if n_atk > 0:
        env[:n_atk] = 0.5 * (1.0 - np.cos(math.pi * np.arange(n_atk) / n_atk))
    if n_rel > 0:
        env[-n_rel:] = 0.5 * (1.0 + np.cos(math.pi * np.arange(n_rel) / n_rel))

    # 5-voice ensemble spread across stereo field with gentle organic vibrato
    detunes = [-6.5, -2.8, 0.0, 2.8, 6.5]
    pans = [-0.65, -0.32, 0.0, 0.32, 0.65]
    out = np.zeros((n, 2), dtype=np.float64)

    for cents, pan in zip(detunes, pans):
        ratio = 2.0 ** (cents / 1200.0)
        f0 = freq * ratio
        phase0 = rng.uniform(0.0, 2.0 * math.pi)
        vib_rate = rng.uniform(0.22, 0.38)
        vib_depth = 0.0014  # subtle ~2.4 cents organic drift
        inst_phase = 2.0 * math.pi * f0 * t + phase0 + (vib_depth * f0 / vib_rate) * np.sin(2.0 * math.pi * vib_rate * t)

        # Warm mellow harmonic profile (strong fundamental, soft 2nd, tiny 3rd)
        voice = (
            0.70 * np.sin(inst_phase)
            + 0.22 * np.sin(2.0 * inst_phase + 0.5)
            + 0.06 * np.sin(3.0 * inst_phase + 1.1)
            + 0.02 * np.sin(4.0 * inst_phase + 1.7)
        )
        angle = (pan + 1.0) * 0.25 * math.pi
        out[:, 0] += voice * math.cos(angle)
        out[:, 1] += voice * math.sin(angle)

    out /= len(detunes)
    out *= (env * amp)[:, None]
    return out


def make_felt_piano_pluck(freq: float, dur_sec: float, amp: float, warmth: float = 0.75) -> np.ndarray:
    """Synthesize a smooth felt-piano / warm wooden string note with zero harshness."""
    n = int(round(dur_sec * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Soft felt hammer attack (14 ms cosine rise)
    n_atk = max(1, int(0.014 * SR))
    atk_env = np.ones(n, dtype=np.float64)
    atk_env[:n_atk] = 0.5 * (1.0 - np.cos(math.pi * np.arange(n_atk) / n_atk))

    # Smooth tail fade-out
    n_tail = int(0.55 * SR)
    tail_env = np.ones(n, dtype=np.float64)
    if n_tail < n:
        tail_env[-n_tail:] = 0.5 * (1.0 + np.cos(math.pi * np.arange(n_tail) / n_tail))

    # Subtle dual-string piano/guzheng unison beat (0.9 cents)
    unison_ratio = 2.0 ** (0.9 / 1200.0)
    inharm = 0.00022
    sig = np.zeros(n, dtype=np.float64)

    # Smoothly decaying harmonics (higher partials decay much faster = felt tone)
    weights = [1.0, 0.42 * warmth, 0.18 * warmth, 0.075 * warmth, 0.028 * warmth]
    for k, w in enumerate(weights, start=1):
        fk = freq * k * math.sqrt(1.0 + inharm * k * k)
        if fk >= SR * 0.35:
            break
        decay = 0.42 + 0.52 * (k ** 1.35) + (freq / 900.0) * 0.35
        env_k = np.exp(-t * decay)
        s1 = np.sin(2.0 * math.pi * fk * t + 0.25 * k)
        s2 = np.sin(2.0 * math.pi * (fk * unison_ratio) * t + 0.9 * k)
        sig += w * env_k * (0.62 * s1 + 0.38 * s2)

    # Gentle low-frequency felt hammer body thump (very subtle, warm)
    thump_env = np.exp(-t * 38.0) * atk_env
    thump = 0.06 * thump_env * np.sin(2.0 * math.pi * min(freq * 0.5, 165.0) * t)

    sig = (sig / sum(weights)) + thump
    return sig * atk_env * tail_env * amp


def make_velvet_bell(freq: float, dur_sec: float, amp: float) -> np.ndarray:
    """Synthesize a soft, distant bronze ferry bell struck with a velvet mallet."""
    n = int(round(dur_sec * SR))
    t = np.arange(n, dtype=np.float64) / SR

    n_atk = int(0.035 * SR)
    env_atk = np.ones(n, dtype=np.float64)
    env_atk[:n_atk] = 0.5 * (1.0 - np.cos(math.pi * np.arange(n_atk) / n_atk))

    n_tail = int(1.0 * SR)
    env_tail = np.ones(n, dtype=np.float64)
    if n_tail < n:
        env_tail[-n_tail:] = 0.5 * (1.0 + np.cos(math.pi * np.arange(n_tail) / n_tail))

    partials = [
        (1.00, 1.00, 0.36),
        (2.00, 0.34, 0.65),
        (2.756, 0.12, 1.15),
    ]
    sig = np.zeros(n, dtype=np.float64)
    for ratio, weight, decay in partials:
        sig += weight * np.exp(-t * decay) * np.sin(2.0 * math.pi * (freq * ratio) * t)

    return sig * env_atk * env_tail * amp


def make_silky_river_bed(amp: float) -> np.ndarray:
    """Create an ultra-smooth, warm nocturnal river-air bed with exact loop wrap."""
    rng = np.random.default_rng(20261125)
    wl = rng.standard_normal(N_SAMPLES)
    wr = rng.standard_normal(N_SAMPLES)

    freqs = np.fft.rfftfreq(N_SAMPLES, d=1.0 / SR)
    # Warm velvet air band: gentle 120 Hz HP -> smooth 380 Hz LP (no harsh hiss)
    lp = 1.0 / (1.0 + (freqs / 360.0) ** 3)
    hp = (freqs / 120.0) ** 2 / (1.0 + (freqs / 120.0) ** 2)
    pink = 1.0 / np.maximum(freqs, 25.0) ** 0.5
    filt = lp * hp * pink
    filt[0] = 0.0

    bed_l = np.fft.irfft(np.fft.rfft(wl) * filt, n=N_SAMPLES)
    bed_r = np.fft.irfft(np.fft.rfft(wr) * filt, n=N_SAMPLES)

    peak = max(np.max(np.abs(bed_l)), np.max(np.abs(bed_r)), 1e-9)
    bed_l /= peak
    bed_r /= peak

    t = np.arange(N_SAMPLES, dtype=np.float64) / TOTAL_SEC
    lfo_l = 0.78 + 0.22 * np.sin(2.0 * math.pi * 4.0 * t)
    lfo_r = 0.78 + 0.22 * np.sin(2.0 * math.pi * 4.0 * t + 1.2)
    return np.column_stack((bed_l * lfo_l, bed_r * lfo_r)) * amp


def make_hall_ir(rt60_sec: float = 3.8, predelay_ms: float = 28.0, seed: int = 42) -> np.ndarray:
    """Generate a dense, frequency-damped stereo hall impulse response."""
    rng = np.random.default_rng(seed)
    n_ir = int(round((rt60_sec + 0.6) * SR))
    t = np.arange(n_ir, dtype=np.float64) / SR
    predelay_s = predelay_ms * 0.001

    # Smooth bloom attack after predelay + exponential RT60 decay
    decay_rate = math.log(1000.0) / rt60_sec
    t_eff = np.maximum(0.0, t - predelay_s)
    bloom = 1.0 - np.exp(-t_eff / 0.085)
    env = np.where(t >= predelay_s, bloom * np.exp(-t_eff * decay_rate), 0.0)

    # Decorrelated stereo Gaussian noise -> smooth diffuse tail
    ir_l = rng.standard_normal(n_ir) * env
    ir_r = rng.standard_normal(n_ir) * env

    # Warm hall damping: low-pass the IR smoothly above 2.6 kHz & HP below 90 Hz
    freqs = np.fft.rfftfreq(n_ir, d=1.0 / SR)
    lp = 1.0 / (1.0 + (freqs / 2400.0) ** 2)
    hp = (freqs / 95.0) ** 2 / (1.0 + (freqs / 95.0) ** 2)
    shape = lp * hp
    shape[0] = 0.0

    ir_l = np.fft.irfft(np.fft.rfft(ir_l) * shape, n=n_ir)
    ir_r = np.fft.irfft(np.fft.rfft(ir_r) * shape, n=n_ir)

    # Normalize IR energy so wet level is predictable
    energy = math.sqrt(float(np.mean(ir_l ** 2 + ir_r ** 2)) * n_ir * 0.5)
    if energy > 0.0:
        ir_l /= energy
        ir_r /= energy
    return np.column_stack((ir_l, ir_r))


def apply_fft_circular_reverb(stereo: np.ndarray, ir: np.ndarray, wet: float = 0.45) -> np.ndarray:
    """Apply true stereo circular convolution reverb via FFT (exact loop wrap)."""
    ir_padded = np.zeros((N_SAMPLES, 2), dtype=np.float64)
    n_ir = min(len(ir), N_SAMPLES)
    ir_padded[:n_ir] = ir[:n_ir]

    # Cross-feed slight stereo width in wet bus
    wet_l = np.fft.irfft(np.fft.rfft(stereo[:, 0]) * np.fft.rfft(ir_padded[:, 0]), n=N_SAMPLES)
    wet_r = np.fft.irfft(np.fft.rfft(stereo[:, 1]) * np.fft.rfft(ir_padded[:, 1]), n=N_SAMPLES)
    # Blend 15% cross-channel diffusion for cohesive space
    wet_out_l = 0.85 * wet_l + 0.15 * wet_r
    wet_out_r = 0.85 * wet_r + 0.15 * wet_l

    out = np.empty_like(stereo)
    out[:, 0] = stereo[:, 0] * (1.0 - wet * 0.35) + wet_out_l * wet
    out[:, 1] = stereo[:, 1] * (1.0 - wet * 0.35) + wet_out_r * wet
    return out


def apply_mastering_eq(stereo: np.ndarray) -> np.ndarray:
    """Apply velvety nocturnal film-score EQ in frequency domain (exact loop wrap)."""
    freqs = np.fft.rfftfreq(N_SAMPLES, d=1.0 / SR)

    # 1. Clean sub high-pass below 34 Hz
    hp = (freqs / 34.0) ** 4 / (1.0 + (freqs / 34.0) ** 4)
    # 2. Gentle warm low-mid bloom around 180 Hz (+1.2 dB)
    warm_bell = 1.0 + 0.15 * np.exp(-0.5 * ((np.log2(np.maximum(freqs, 20.0) / 180.0)) / 0.75) ** 2)
    # 3. Gentle de-harsh dip around 3.0 kHz (-2.5 dB) to remove digital graininess
    deharsh = 1.0 - 0.25 * np.exp(-0.5 * ((np.log2(np.maximum(freqs, 20.0) / 3000.0)) / 0.65) ** 2)
    # 4. Soft nocturnal top-end rolloff above 6.5 kHz
    velvet_lp = 1.0 / (1.0 + (freqs / 6800.0) ** 2)

    eq = hp * warm_bell * deharsh * velvet_lp
    eq[0] = 0.0

    out = np.empty_like(stereo)
    out[:, 0] = np.fft.irfft(np.fft.rfft(stereo[:, 0]) * eq, n=N_SAMPLES)
    out[:, 1] = np.fft.irfft(np.fft.rfft(stereo[:, 1]) * eq, n=N_SAMPLES)
    return out


def build_track() -> np.ndarray:
    """Compose and render the polished 48-second Yongchang Riverbank ambient loop."""
    rng = np.random.default_rng(20260525)
    pad_bus = np.zeros((N_SAMPLES, 2), dtype=np.float64)
    lead_bus = np.zeros((N_SAMPLES, 2), dtype=np.float64)

    # 1. Silky Mist Pad + Deep Sub Foundation (2 bars = 8.0 s per chord)
    chords = [
        (0.0, 9.8, ["D2", "D3", "A3", "E4", "F4"], 0.17),       # Dm9
        (8.0, 9.8, ["C2", "C3", "G3", "D4", "E4"], 0.17),       # C6/9
        (16.0, 9.8, ["Bb1", "Bb2", "F3", "A3", "D4"], 0.165),   # Bbmaj7
        (24.0, 9.8, ["G1", "G2", "D3", "A3", "Bb3"], 0.165),    # Gm9
        (32.0, 9.8, ["A1", "A2", "E3", "G3", "C4"], 0.165),     # Am7
        (40.0, 9.8, ["C2", "C3", "G3", "D4", "E4"], 0.165),     # Cadd9 -> Dm9
    ]
    for start_s, dur_s, note_names, base_amp in chords:
        per_note_amp = base_amp / math.sqrt(len(note_names))
        for i, name in enumerate(note_names):
            # Sub note sits slightly softer so it supports without muddiness
            scale = 0.68 if i == 0 else 1.0
            sig = make_warm_pad_voice(NOTES[name], dur_s, per_note_amp * scale, rng)
            add_wrapped_stereo(pad_bus, int(round(start_s * SR)), sig)

    # Gentle breathing LFO (3 cycles in 48 s)
    t_norm = np.arange(N_SAMPLES, dtype=np.float64) / TOTAL_SEC
    pad_breath = 0.90 + 0.10 * np.sin(2.0 * math.pi * 3.0 * t_norm)
    pad_bus *= pad_breath[:, None]

    # 2. Felt-Piano / Warm Wooden Pluck Melody (preserving the lyrical motif)
    # (time_sec, note, dur_sec, amp, warmth, pan)
    melody_events = [
        # Phrase 1 (Bars 1-2)
        (1.0, "A4", 5.0, 0.21, 0.72, -0.18),
        (2.5, "F4", 4.6, 0.17, 0.65, 0.14),
        (4.5, "E4", 5.0, 0.19, 0.68, -0.08),
        (6.0, "D4", 5.6, 0.18, 0.62, 0.08),
        # Phrase 2 (Bars 3-4)
        (9.5, "E4", 4.2, 0.17, 0.68, 0.20),
        (11.0, "G4", 4.6, 0.19, 0.72, -0.16),
        (13.0, "A4", 5.4, 0.21, 0.76, 0.04),
        (15.0, "C5", 5.0, 0.16, 0.66, -0.22),
        # Phrase 3 (Bars 5-6)
        (17.5, "D5", 5.6, 0.18, 0.74, 0.16),
        (19.5, "A4", 5.0, 0.17, 0.66, -0.14),
        (21.5, "F4", 5.0, 0.16, 0.60, 0.18),
        # Phrase 4 (Bars 7-8)
        (25.0, "D4", 5.2, 0.19, 0.62, -0.10),
        (27.0, "A3", 5.4, 0.17, 0.56, 0.14),
        (29.5, "B3", 5.0, 0.16, 0.60, -0.18),
        (31.0, "D4", 5.0, 0.17, 0.64, 0.10),
        # Phrase 5 (Bars 9-10)
        (33.5, "E4", 4.6, 0.18, 0.70, -0.16),
        (35.0, "G4", 4.6, 0.19, 0.74, 0.16),
        (37.0, "A4", 5.4, 0.20, 0.75, -0.04),
        # Phrase 6 (Bars 11-12)
        (41.0, "G4", 5.0, 0.17, 0.66, 0.20),
        (43.0, "E4", 5.2, 0.17, 0.62, -0.14),
        (45.5, "D4", 6.0, 0.16, 0.58, 0.06),
    ]
    for t_s, note, dur_s, amp, warmth, pan in melody_events:
        sig = make_felt_piano_pluck(NOTES[note], dur_s, amp, warmth=warmth)
        add_wrapped(lead_bus, int(round(t_s * SR)), sig, pan=pan)

    # 3. Distant Velvet-Mallet Ferry Bell Harmonics
    bell_events = [
        (14.0, "A5", 7.5, 0.042, 0.28),
        (38.5, "D5", 8.0, 0.048, -0.26),
    ]
    for t_s, note, dur_s, amp, pan in bell_events:
        sig = make_velvet_bell(NOTES[note], dur_s, amp)
        add_wrapped(lead_bus, int(round(t_s * SR)), sig, pan=pan)

    # True dense stereo hall convolution reverb (zero grainy echo!)
    hall_lead = make_hall_ir(rt60_sec=4.2, predelay_ms=32.0, seed=101)
    hall_pad = make_hall_ir(rt60_sec=3.6, predelay_ms=18.0, seed=202)
    lead_wet = apply_fft_circular_reverb(lead_bus, hall_lead, wet=0.52)
    pad_wet = apply_fft_circular_reverb(pad_bus, hall_pad, wet=0.34)

    # 4. Ultra-silky nocturnal river-air bed
    river_bed = make_silky_river_bed(amp=0.015)

    mix = pad_wet + lead_wet + river_bed
    mix = apply_mastering_eq(mix)

    # Gentle soft saturation and headroom calibration
    mix = np.tanh(mix * 1.08) / 1.08
    peak = float(np.max(np.abs(mix)))
    if peak > 0.0:
        target_peak = 10.0 ** (-3.5 / 20.0)
        mix *= target_peak / peak

    return mix


def write_wav_16bit(path: Path, stereo: np.ndarray) -> None:
    """Write stereo float64 [-1, 1] array to 16-bit PCM WAV."""
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.round(stereo * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def main() -> None:
    repo_root = Path(__file__).resolve().parents[2]
    out_path = repo_root / "audio" / "bgm" / "yongchang_riverbank_ambient.wav"
    stereo = build_track()
    write_wav_16bit(out_path, stereo)

    rms = float(np.sqrt(np.mean(stereo ** 2)))
    peak = float(np.max(np.abs(stereo)))
    rms_db = 20.0 * math.log10(max(rms, 1e-12))
    peak_db = 20.0 * math.log10(max(peak, 1e-12))
    seam_diff = float(np.max(np.abs(stereo[0] - stereo[-1])))
    size_mb = os.path.getsize(out_path) / (1024.0 * 1024.0)

    print(f"Generated: {out_path}")
    print(f"Duration:  {TOTAL_SEC:.2f} s ({N_SAMPLES} samples @ {SR} Hz stereo)")
    print(f"File size: {size_mb:.2f} MB")
    print(f"RMS:       {rms_db:.2f} dBFS | Peak: {peak_db:.2f} dBFS")
    print(f"Seam diff: {seam_diff:.6f} (end->start sample delta)")


if __name__ == "__main__":
    main()
