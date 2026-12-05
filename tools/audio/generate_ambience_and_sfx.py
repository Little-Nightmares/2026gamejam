"""Generate seamless nocturnal river ambience and organic Foley/UI SFX for Yongchang Etchings.

All assets are deterministic 44.1 kHz 16-bit PCM WAVs:
  - audio/ambience/ancient_river_night.wav (32.0 s stereo seamless loop, RMS -24 dBFS)
  - audio/sfx/footstep_stone_01..04.wav    (mono damp-stone footsteps for AudioStreamRandomizer)
  - audio/sfx/footstep_brake.wav           (mono soft stone scuff)
  - audio/sfx/lantern_on.wav               (mono subtle brass + warm flame ignite)
  - audio/sfx/lantern_off.wav              (mono gentle breath extinguish + brass settle)
  - audio/sfx/door_transition.wav          (mono soft timber door latch/close)
  - audio/sfx/ui_interact.wav              (mono restrained warm wood tap)
"""

from __future__ import annotations

import math
import json
import wave
from pathlib import Path

import numpy as np

SR = 44100
REPO_ROOT = Path(__file__).resolve().parents[2]
AMB_DIR = REPO_ROOT / "audio" / "ambience"
SFX_DIR = REPO_ROOT / "audio" / "sfx"


def write_wav(path: Path, data: np.ndarray) -> None:
    manifest = SFX_DIR / "pack_manifest.json"
    if manifest.exists():
        formal = {row["path"] for row in json.loads(manifest.read_text(encoding="utf-8"))["files"]}
        if path.relative_to(REPO_ROOT).as_posix() in formal:
            print("Keep formal SFX:", path.name)
            return
    path.parent.mkdir(parents=True, exist_ok=True)
    if data.ndim == 1:
        channels = 1
        clipped = np.clip(np.round(data * 32767.0), -32768, 32767).astype("<i2")
    else:
        channels = data.shape[1]
        clipped = np.clip(np.round(data * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(clipped.tobytes())


def spectral_filter(sig: np.ndarray, hp_hz: float, lp_hz: float, pink_exp: float = 0.0) -> np.ndarray:
    """Apply smooth frequency-domain bandpass/pink shaping (exact periodic wrap)."""
    n = len(sig)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    hp = (freqs / hp_hz) ** 2 / (1.0 + (freqs / hp_hz) ** 2) if hp_hz > 0 else 1.0
    lp = 1.0 / (1.0 + (freqs / lp_hz) ** 3) if lp_hz > 0 else 1.0
    pink = 1.0 / np.maximum(freqs, 20.0) ** pink_exp if pink_exp > 0 else 1.0
    filt = hp * lp * pink
    filt[0] = 0.0
    return np.fft.irfft(np.fft.rfft(sig) * filt, n=n)


def generate_river_ambience() -> None:
    """Synthesize a 32-second seamlessly looping night canal & gentle alley breeze."""
    dur = 32.0
    n = int(round(dur * SR))
    rng = np.random.default_rng(2026112501)
    t_norm = np.arange(n, dtype=np.float64) / dur

    # Layer 1: Deep calm canal flow (110 Hz - 420 Hz warm water body)
    wl = spectral_filter(rng.standard_normal(n), hp_hz=95.0, lp_hz=420.0, pink_exp=0.55)
    wr = spectral_filter(rng.standard_normal(n), hp_hz=95.0, lp_hz=420.0, pink_exp=0.55)
    wl /= max(np.max(np.abs(wl)), 1e-9)
    wr /= max(np.max(np.abs(wr)), 1e-9)

    # Slow periodic swells (integer cycles in 32 s)
    swell_l = 0.72 + 0.18 * np.sin(2.0 * math.pi * 3.0 * t_norm) + 0.10 * np.sin(2.0 * math.pi * 7.0 * t_norm + 0.8)
    swell_r = 0.72 + 0.18 * np.sin(2.0 * math.pi * 3.0 * t_norm + 1.3) + 0.10 * np.sin(2.0 * math.pi * 7.0 * t_norm + 2.1)

    # Layer 2: Soft stone-bank lapping ripples (500 Hz - 1400 Hz, gently modulated)
    rl = spectral_filter(rng.standard_normal(n), hp_hz=480.0, lp_hz=1350.0, pink_exp=0.35)
    rr = spectral_filter(rng.standard_normal(n), hp_hz=480.0, lp_hz=1350.0, pink_exp=0.35)
    rl /= max(np.max(np.abs(rl)), 1e-9)
    rr /= max(np.max(np.abs(rr)), 1e-9)
    lap_l = np.maximum(0.0, np.sin(2.0 * math.pi * 5.0 * t_norm + 0.2 * np.sin(2.0 * math.pi * 2.0 * t_norm))) ** 2.2
    lap_r = np.maximum(0.0, np.sin(2.0 * math.pi * 5.0 * t_norm + 1.5 + 0.2 * np.sin(2.0 * math.pi * 2.0 * t_norm))) ** 2.2

    # Layer 3: Subtle distant night air through willow/alley (180 Hz - 340 Hz)
    air_l = spectral_filter(rng.standard_normal(n), hp_hz=170.0, lp_hz=340.0, pink_exp=0.6)
    air_r = spectral_filter(rng.standard_normal(n), hp_hz=170.0, lp_hz=340.0, pink_exp=0.6)
    air_l /= max(np.max(np.abs(air_l)), 1e-9)
    air_r /= max(np.max(np.abs(air_r)), 1e-9)
    breeze = 0.55 + 0.45 * np.sin(2.0 * math.pi * 2.0 * t_norm - 0.6)

    stereo = np.column_stack((
        0.58 * wl * swell_l + 0.24 * rl * (0.25 + 0.75 * lap_l) + 0.26 * air_l * breeze,
        0.58 * wr * swell_r + 0.24 * rr * (0.25 + 0.75 * lap_r) + 0.26 * air_r * breeze,
    ))

    # Calibrate to -24.0 dBFS RMS (ideal calm ambience bed)
    rms = float(np.sqrt(np.mean(stereo ** 2)))
    target_rms = 10.0 ** (-24.0 / 20.0)
    stereo *= target_rms / max(rms, 1e-9)

    out_path = AMB_DIR / "ancient_river_night.wav"
    write_wav(out_path, stereo)
    seam = float(np.max(np.abs(stereo[0] - stereo[-1])))
    print(f"Ambience: {out_path.name} | 32.0s stereo | RMS -24.0 dBFS | seam={seam:.6f}")


def normalize_peak(sig: np.ndarray, peak_db: float = -6.0) -> np.ndarray:
    peak = float(np.max(np.abs(sig)))
    if peak <= 1e-9:
        return sig
    return sig * (10.0 ** (peak_db / 20.0) / peak)


def generate_footsteps() -> None:
    """Synthesize 4 organic damp-stone footsteps + 1 soft brake scuff."""
    variants = [
        (108.0, 920.0, 2100.0, 0.125, 11),
        (118.0, 1050.0, 2350.0, 0.118, 22),
        (98.0, 860.0, 1950.0, 0.132, 33),
        (112.0, 980.0, 2200.0, 0.122, 44),
    ]
    for idx, (f_thump, f_mid, f_grit, dur, seed) in enumerate(variants, start=1):
        rng = np.random.default_rng(seed)
        n = int(round(dur * SR))
        t = np.arange(n, dtype=np.float64) / SR

        # Soft 3 ms rise to avoid digital click
        atk = np.minimum(1.0, t / 0.003)
        tail = np.where(t > dur - 0.025, np.maximum(0.0, (dur - t) / 0.025), 1.0)

        # Heel/sole low body thud with slight pitch drop
        f_inst = f_thump * (1.0 + 0.35 * np.exp(-t * 65.0))
        thump = 0.70 * np.exp(-t * 42.0) * np.sin(2.0 * math.pi * f_inst * t)

        # Stone tap mid resonance
        mid_noise = spectral_filter(rng.standard_normal(n), hp_hz=f_mid * 0.65, lp_hz=f_mid * 1.45)
        mid_noise /= max(np.max(np.abs(mid_noise)), 1e-9)
        tap = 0.45 * np.exp(-t * 58.0) * mid_noise

        # Subtle damp grit contact
        grit = spectral_filter(rng.standard_normal(n), hp_hz=f_grit * 0.7, lp_hz=f_grit * 1.4)
        grit /= max(np.max(np.abs(grit)), 1e-9)
        grit_sig = 0.22 * np.exp(-t * 85.0) * grit

        sig = normalize_peak((thump + tap + grit_sig) * atk * tail, peak_db=-5.0)
        write_wav(SFX_DIR / f"footstep_stone_0{idx}.wav", sig)

    # Soft brake scuff on stone
    rng = np.random.default_rng(55)
    dur_b = 0.185
    nb = int(round(dur_b * SR))
    tb = np.arange(nb, dtype=np.float64) / SR
    env_b = np.sin(math.pi * np.clip(tb / dur_b, 0.0, 1.0)) ** 1.4
    scuff = spectral_filter(rng.standard_normal(nb), hp_hz=650.0, lp_hz=2600.0, pink_exp=0.3)
    scuff /= max(np.max(np.abs(scuff)), 1e-9)
    low_b = 0.35 * np.exp(-tb * 28.0) * np.sin(2.0 * math.pi * 92.0 * tb)
    sig_b = normalize_peak((0.65 * scuff * env_b) + low_b, peak_db=-7.0)
    write_wav(SFX_DIR / "footstep_brake.wav", sig_b)
    print("SFX: footstep_stone_01..04.wav + footstep_brake.wav")


def generate_lantern_and_ui_sfx() -> None:
    """Synthesize lantern toggle, wooden door transition, and restrained UI wood tap."""
    # 1. Lantern ON: tiny brass ring click + soft warm flame ignite whoosh
    rng = np.random.default_rng(66)
    dur_on = 0.28
    n = int(round(dur_on * SR))
    t = np.arange(n, dtype=np.float64) / SR
    brass = (
        0.28 * np.exp(-t * 32.0) * np.sin(2.0 * math.pi * 1980.0 * t)
        + 0.14 * np.exp(-t * 45.0) * np.sin(2.0 * math.pi * 3140.0 * t)
    )
    whoosh_n = spectral_filter(rng.standard_normal(n), hp_hz=220.0, lp_hz=1100.0, pink_exp=0.45)
    whoosh_n /= max(np.max(np.abs(whoosh_n)), 1e-9)
    whoosh_env = np.exp(-((t - 0.085) / 0.055) ** 2)
    sig_on = normalize_peak(brass * np.minimum(1.0, t / 0.002) + 0.65 * whoosh_n * whoosh_env, peak_db=-6.0)
    write_wav(SFX_DIR / "lantern_on.wav", sig_on)

    # 2. Lantern OFF: soft breath extinguish + quiet brass settle
    dur_off = 0.24
    n = int(round(dur_off * SR))
    t = np.arange(n, dtype=np.float64) / SR
    puff = spectral_filter(rng.standard_normal(n), hp_hz=180.0, lp_hz=820.0, pink_exp=0.5)
    puff /= max(np.max(np.abs(puff)), 1e-9)
    puff_env = np.exp(-((t - 0.06) / 0.05) ** 2)
    settle = 0.18 * np.exp(-np.maximum(0.0, t - 0.04) * 38.0) * np.sin(2.0 * math.pi * 1650.0 * t) * (t >= 0.04)
    sig_off = normalize_peak(0.72 * puff * puff_env + settle, peak_db=-7.0)
    write_wav(SFX_DIR / "lantern_off.wav", sig_off)

    # 3. Door transition: warm wooden latch + soft timber thud
    dur_d = 0.34
    n = int(round(dur_d * SR))
    t = np.arange(n, dtype=np.float64) / SR
    wood_thud = (
        0.65 * np.exp(-t * 20.0) * np.sin(2.0 * math.pi * 88.0 * t)
        + 0.35 * np.exp(-t * 30.0) * np.sin(2.0 * math.pi * 176.0 * t)
    )
    latch_t = np.maximum(0.0, t - 0.075)
    latch = (
        0.42 * np.exp(-latch_t * 55.0) * np.sin(2.0 * math.pi * 340.0 * latch_t)
        + 0.22 * np.exp(-latch_t * 75.0) * np.sin(2.0 * math.pi * 620.0 * latch_t)
    ) * (t >= 0.075)
    rub = spectral_filter(rng.standard_normal(n), hp_hz=160.0, lp_hz=680.0, pink_exp=0.5)
    rub /= max(np.max(np.abs(rub)), 1e-9)
    rub_env = np.sin(math.pi * np.clip(t / dur_d, 0.0, 1.0)) ** 1.6
    sig_d = normalize_peak((wood_thud + latch + 0.25 * rub * rub_env) * np.minimum(1.0, t / 0.004), peak_db=-6.0)
    write_wav(SFX_DIR / "door_transition.wav", sig_d)

    # 4. UI interact: warm restrained wooden tap
    dur_u = 0.085
    n = int(round(dur_u * SR))
    t = np.arange(n, dtype=np.float64) / SR
    tap = (
        0.65 * np.exp(-t * 68.0) * np.sin(2.0 * math.pi * 410.0 * t)
        + 0.30 * np.exp(-t * 95.0) * np.sin(2.0 * math.pi * 890.0 * t)
    ) * np.minimum(1.0, t / 0.002)
    sig_u = normalize_peak(tap, peak_db=-8.0)
    write_wav(SFX_DIR / "ui_interact.wav", sig_u)
    print("SFX: lantern_on.wav, lantern_off.wav, door_transition.wav, ui_interact.wav")


def generate_watch_storm() -> None:
    """Deterministic local synthesis; no paid service or downloaded recordings.

    Storm loop uses periodic FFT noise and integer-cycle modulation. Thunder
    has a short attack and a diffuse delayed low-frequency tail, peak -6 dBFS.
    """
    rng = np.random.default_rng(121203)
    for name, seconds, close in [("thunder_distant_rumble", 4.8, False),
                                  ("thunder_crack_close", 3.6, True),
                                  ("rain_storm_loop", 12.0, None)]:
        n = round(seconds * SR)
        t = np.arange(n) / SR
        channels = []
        for channel in range(2):
            noise = rng.standard_normal(n)
            if close is None:
                rain = spectral_filter(noise, 450, 8200, 0.25)
                water = spectral_filter(rng.standard_normal(n), 90, 740, 0.3)
                water /= max(abs(water).max(), 1e-9)
                rain /= max(abs(rain).max(), 1e-9)
                signal = rain * (0.62 + 0.14*np.sin(2*np.pi*3*t/seconds+channel)) + water*0.18
                # Tiny zero-cross seam, without audible long fades.
                signal *= np.minimum(1, np.minimum(t,seconds-t)*400)
            else:
                body = spectral_filter(noise, 32, 480 if close else 230, 0.65)
                body /= max(abs(body).max(), 1e-9)
                envelope = (1-np.exp(-t*(65 if close else 12))) * np.exp(-t/(0.85 if close else 1.4))
                signal = body * envelope * (0.68 + 0.24*np.sin(t*12+channel))
                if close:
                    crack = spectral_filter(rng.standard_normal(n), 900, 9500, 0.1)
                    crack /= max(abs(crack).max(), 1e-9)
                    signal += crack*np.exp(-t*28)*np.minimum(t*1000,1)*0.70
                signal *= np.minimum(1,(seconds-t)/0.18)
            signal[0] = signal[-1] = 0
            channels.append(signal)
        stereo = np.column_stack(channels)
        stereo *= (10**((-15 if close is None else -6)/20))/max(abs(stereo).max(),1e-9)
        write_wav(SFX_DIR / (name+".wav"), stereo)
        print("Storm SFX:", name, seconds)


def generate_watch_rhythm() -> None:
    """118 BPM, eight 4/4 bars, locally synthesized replaceable drum bed."""
    duration = 32 * 60 / 118
    n = round(duration * SR)
    t = np.arange(n) / SR
    mix = np.zeros((n,2))
    rng = np.random.default_rng(13118)
    # Wrap each instrument tail into the beginning for an integral-bar loop.
    for beat in range(32):
        hit_n = round(0.48 * SR)
        hit_t = np.arange(hit_n) / SR
        kick_phase = 2*np.pi*(46*hit_t + 34*0.035*(1-np.exp(-hit_t/0.035)))
        drum = np.sin(kick_phase)*np.exp(-hit_t*10)*(1-np.exp(-hit_t*600))
        drum += 0.18*np.sin(2*np.pi*91*hit_t)*np.exp(-hit_t*22)
        knock = rng.standard_normal(hit_n)*np.exp(-hit_t*110)*0.08
        knock += np.sin(2*np.pi*830*hit_t)*np.exp(-hit_t*65)*0.11
        signal = drum*(0.70 if beat%4==0 else 0.42)+knock
        indices = (round(beat*60/118*SR)+np.arange(hit_n))%n
        for ch in range(2):mix[indices,ch]+=signal*(1.0 if beat%2==ch else 0.90)
        # Offbeat wood clapper, restrained to leave space for readable SFX.
        ticks=np.sin(2*np.pi*1210*hit_t)*np.exp(-hit_t*90)*(1-np.exp(-hit_t*1200))*0.09
        indices=(round((beat+0.5)*60/118*SR)+np.arange(hit_n))%n
        mix[indices,beat%2]+=ticks
    mix *= 10**(-9/20)/max(abs(mix).max(),1e-9)
    edge=np.minimum(1,np.minimum(t,duration-t)*1200)
    mix*=edge[:,None]
    mix[0]=mix[-1]=0
    path=REPO_ROOT / "audio/bgm/night_watch_rhythm_118bpm_guide.wav"
    write_wav(path,mix)
    print(f"WATCH_RHYTHM bpm=118 bars=8 frames={n} seconds={n/SR:.6f}")


def main() -> None:
    generate_river_ambience()
    generate_footsteps()
    generate_lantern_and_ui_sfx()


if __name__ == "__main__":
    import sys
    if "--watch-rhythm" in sys.argv:generate_watch_rhythm()
    elif "--watch-storm" in sys.argv:generate_watch_storm()
    else:main()
