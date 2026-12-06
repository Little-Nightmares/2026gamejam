"""Generate and seamlessly loop-condition ambient BGM for Yongchang Etchings via Lyria 3.5.

Usage:
  1) Call Lyria 3.5 API (requires GEMINI_API_KEY env var and network):
     python tools/audio/generate_lyria_bgm.py --call-api
  2) Post-process raw MP3 into a seamlessly loopable 44.1 kHz stereo WAV for Godot:
     python tools/audio/generate_lyria_bgm.py --postprocess
"""

from __future__ import annotations

import argparse
import base64
import math
import os
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_SCREENSHOTS = [
    REPO_ROOT / ".runtime" / "codixel_street" / "ancient_walk" / "0000.png",
]

VARIANTS: dict[str, dict[str, str]] = {
    "default": {
        "raw_mp3": "ancient_watergate_night_raw.mp3",
        "raw_wav": "ancient_watergate_night_decoded.wav",
        "out_wav": "ancient_watergate_night.wav",
        "prompt": (
            "Purely instrumental minimalist indie game ambient soundtrack for a heavy, melancholic yet "
            "faintly hopeful historical night scene (\"Watergate Night — Holding the Line\"), inspired by "
            "the dim amber lantern glowing against dark overcast night waters, shadowed willow silhouettes, "
            "and the quiet weight of families preparing for evacuation in this screenshot. Slow, contemplative "
            "tempo around 58 BPM in D minor / D Dorian with only a subtle, understated hint of East Asian "
            "pentatonic color—completely acoustic-organic and cinematic, strictly NO synthwave, NO retro "
            "electronic leads, NO vocals, and NO environmental sound effects (no rain, no water, no wind). "
            "Emotional core: predominantly somber, brooding, and overcast with the quiet weight of impending "
            "hardship, yet pierced by a fragile, persistent glimmer of human hope—like a single lantern "
            "refusing to go out in the dark. Melodic character: intimate, softly muted felt piano carrying a "
            "poignant, aching, deeply memorable minor-key melodic arc with generous silence and space, moving "
            "from heavy reflection into a tender, luminous upward harmonic lift that feels like bittersweet "
            "hope and quiet endurance, before gently receding back into nocturnal stillness. Instrumentation: "
            "softly muted felt piano, deep resonant solo cello weaving somber pedal tones and aching, singing "
            "low phrases, a dark warm minimalist ambient pad, and a very restrained, distant, deeply muted "
            "low wooden watch-drum pulse tucked softly underneath to add depth and the quiet gravity of a "
            "night watch. Structure over about 3 minutes: opens in sparse shadowed stillness, gradually "
            "deepens as cello and distant muted pulse enter, rises into one poignant, restrained glimmer of "
            "warmth and hope in the second half without ever becoming loud or melodramatic, and settles "
            "calmly back into the opening mood for seamless looping and unintrusive dialogue playback."
        ),
    },
    "piano": {
        "raw_mp3": "ancient_watergate_night_piano_raw.mp3",
        "raw_wav": "ancient_watergate_night_piano_decoded.wav",
        "out_wav": "ancient_watergate_night_piano.wav",
        "prompt": (
            "Purely instrumental minimalist indie game ambient soundtrack for a heavy, melancholic yet "
            "faintly hopeful historical night scene (\"Watergate Night — Holding the Line\"), inspired by "
            "the dim amber lantern glowing against dark overcast night waters, shadowed willow silhouettes, "
            "and the quiet weight of families preparing for evacuation in this screenshot. Slow, contemplative "
            "tempo around 58 BPM in D minor / D Dorian with only a subtle, understated hint of East Asian "
            "pentatonic color—completely acoustic-organic and cinematic, strictly NO cello, NO bowed strings, "
            "NO synthwave, NO retro electronic leads, NO vocals, and NO environmental sound effects (no rain, "
            "no water, no wind). Emotional core: predominantly somber, brooding, and overcast with the quiet "
            "weight of impending hardship, yet pierced by a fragile, persistent glimmer of human hope—like a "
            "single lantern refusing to go out in the dark. Lead instrument: intimate solo acoustic and softly "
            "muted felt piano as the clear centerpiece, carrying both deep resonant left-hand bass chords and "
            "a poignant, aching, deeply memorable right-hand minor-key melodic arc with generous silence and "
            "space, moving from heavy reflection into a tender, luminous upward harmonic lift that feels like "
            "bittersweet hope and quiet endurance, before gently receding back into nocturnal stillness. "
            "Supporting layers: only a very subtle dark warm minimalist ambient pad and a very restrained, "
            "distant, deeply muted low wooden watch-drum pulse tucked softly underneath for nocturnal depth "
            "and the quiet gravity of a night watch. Structure over about 3 minutes: opens in sparse shadowed "
            "solo piano stillness, gradually deepens with warm left-hand resonance and distant muted pulse, "
            "rises into one poignant, restrained glimmer of warmth and hope in the second half without ever "
            "becoming loud or melodramatic, and settles calmly back into the opening mood for seamless looping "
            "and unintrusive dialogue playback."
        ),
    },
    "guqin": {
        "raw_mp3": "ancient_watergate_night_guqin_raw.mp3",
        "raw_wav": "ancient_watergate_night_guqin_decoded.wav",
        "out_wav": "ancient_watergate_night_guqin.wav",
        "prompt": (
            "Purely instrumental minimalist indie game ambient soundtrack for a heavy, melancholic yet "
            "faintly hopeful historical night scene (\"Watergate Night — Holding the Line\"), inspired by "
            "the dim amber lantern glowing against dark overcast night waters, shadowed willow silhouettes, "
            "and the quiet weight of families preparing for evacuation in this screenshot. Slow, contemplative "
            "tempo around 58 BPM in D minor / D Dorian with understated Chinese pentatonic intervals—"
            "completely intimate, minimalist, and cinematic, strictly NO cello, NO western bowed strings, "
            "NO loud traditional folk orchestra, NO erhu, NO synthwave, NO vocals, and NO environmental sound "
            "effects (no rain, no water, no wind). Emotional core: predominantly somber, brooding, and overcast "
            "with the quiet weight of impending hardship, yet pierced by a fragile, persistent glimmer of human "
            "hope—like a single lantern refusing to go out in the dark. Lead instrument: authentic traditional "
            "Chinese seven-string guqin (七弦古琴) as the clear centerpiece—deep, woody, resonant silk-string "
            "plucks, expressive subtle pitch slides, delicate crystalline overtone harmonics, and generous "
            "meditative silence carrying a poignant, aching, deeply memorable melodic arc that moves from heavy "
            "reflection into a tender, luminous upward harmonic lift of bittersweet hope and quiet endurance, "
            "before gently receding back into nocturnal stillness. Supporting layers: only a very subtle dark "
            "warm minimalist ambient pad and a very restrained, distant, deeply muted low wooden watch-drum "
            "pulse tucked softly underneath for nocturnal depth and the quiet gravity of a night watch. "
            "Structure over about 3 minutes: opens in sparse shadowed solo guqin stillness, gradually deepens "
            "with warm low guqin resonance and distant muted pulse, rises into one poignant, restrained glimmer "
            "of warmth and hope in the second half without ever becoming loud or melodramatic, and settles "
            "calmly back into the opening mood for seamless looping and unintrusive dialogue playback."
        ),
    },
    "night_watch_rhythm": {
        "raw_mp3": "night_watch_rhythm_118bpm_raw.mp3",
        "raw_wav": "night_watch_rhythm_118bpm_decoded.wav",
        "out_wav": "night_watch_rhythm_118bpm.wav",
        "no_image": "1",
        "bpm": "126",
        "target_rms_db": "-13.0",
        "prompt": (
            "High-energy, ultra-catchy dark electro-industrial boss battle track at strictly 126 BPM, 4/4 time, "
            "instrumental only, no vocals. Massive, dirty, chest-shaking distorted Reese sub-bass and bouncy, "
            "syncopated gritty synth-bass riff that hits hard and makes your head nod immediately. Ultra-punchy, "
            "crisp, hard-hitting four-on-the-floor electro kick, snapping industrial claps and tight snares with "
            "deep dark cavern reverb tails, and relentless driving 16th-note metallic hats. Clear, addictive "
            "four-stage build and drop structure: opens with an ominous rumbling distorted sub-bass swell, slams "
            "into a super-groovy bouncing kick-and-bass drop, layers in razor-sharp syncopated acid/FM arpeggio "
            "pulses, then explodes into a piercing, unforgettable, anthemic dark sawtooth synth lead melody "
            "soaring over the thunderous low-end bass and pounding drums. Huge sub-bass power, cavernous dark "
            "reverb depth, crisp modern electronic mix, maximum adrenaline and groove like a dark indie action "
            "roguelite banger. Strictly NO traditional Asian instruments, NO Japanese koto, NO guzheng, NO "
            "orchestral filler."
        ),
    },
    "night_watch_ambient_battle": {
        "raw_mp3": "night_watch_ambient_battle_raw.mp3",
        "raw_wav": "night_watch_ambient_battle_decoded.wav",
        "out_wav": "night_watch_ambient_battle.wav",
        "bpm": "118",
        "target_rms_db": "-16.5",
        "prompt": (
            "Dark atmospheric Ming dynasty coastal night-watch battle background music, seamless loopable "
            "ambient tension, 118 BPM, 4/4 time, instrumental only, strictly NO vocals. Inspired by Chinese "
            "traditional guqin low plucks, muted wooden clapper (bangzi) watchman pulses, deep taiko and "
            "war-drum heartbeats, bowed erhu and low cello ostinato building steady tactical suspense "
            "without abrupt stops or jarring transitions. Cinematic indie pixel-art tactical card game "
            "soundtrack, warm low-mid mix, no harsh high frequencies, no rain or environmental SFX, "
            "smooth sustained tail that loops seamlessly over 2 to 3 minutes."
        ),
    },
}


def get_paths(variant: str) -> tuple[Path, Path, Path, str]:
    cfg = VARIANTS[variant]
    return (
        REPO_ROOT / ".runtime" / "audio" / cfg["raw_mp3"],
        REPO_ROOT / ".runtime" / "audio" / cfg["raw_wav"],
        REPO_ROOT / "audio" / "bgm" / cfg["out_wav"],
        cfg["prompt"],
    )


def call_lyria_api(image_paths: list[Path], variant: str) -> None:
    from google import genai

    raw_mp3, _, _, prompt = get_paths(variant)
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        raise RuntimeError("GEMINI_API_KEY environment variable is not set.")

    client = genai.Client(api_key=api_key, http_options={"api_version": "v1beta"})

    inputs: list[dict[str, str]] = [{"type": "text", "text": prompt}]
    for img_path in image_paths:
        if img_path.exists():
            mime = "image/jpeg" if img_path.suffix.lower() in (".jpg", ".jpeg") else "image/png"
            b64 = base64.b64encode(img_path.read_bytes()).decode("utf-8")
            inputs.append({"type": "image", "mime_type": mime, "data": b64})
            print(f"Attached screenshot: {img_path.name} ({mime})")

    interaction = None
    last_err: Exception | None = None
    for model_id in ("lyria-3.5", "lyria-3-pro-preview", "lyria-3-clip-preview"):
        try:
            print(f"Calling {model_id} (v1beta) for variant '{variant}'...")
            interaction = client.interactions.create(
                model=model_id,
                input=inputs,
            )
            print(f"Success with model: {model_id}")
            break
        except Exception as exc:
            print(f"Model {model_id} failed: {exc}")
            last_err = exc
    if interaction is None:
        raise RuntimeError(f"All Lyria models failed. Last error: {last_err}")

    generated_audio = getattr(interaction, "output_audio", None)
    if not generated_audio or not getattr(generated_audio, "data", None):
        raise RuntimeError(f"Lyria 3.5 returned no audio data. Status: {getattr(interaction, 'status', 'unknown')}")

    raw_mp3.parent.mkdir(parents=True, exist_ok=True)
    audio_bytes = base64.b64decode(generated_audio.data)
    raw_mp3.write_bytes(audio_bytes)
    print(f"Saved raw Lyria audio: {raw_mp3} ({len(audio_bytes) / 1024:.1f} KB)")

    out_text = getattr(interaction, "output_text", None)
    if out_text:
        print(f"Model notes:\n{out_text}")


def decode_mp3_to_wav(src_mp3: Path, dst_wav: Path) -> None:
    cmd = [
        "ffmpeg",
        "-y",
        "-i",
        str(src_mp3),
        "-ar",
        str(SR),
        "-ac",
        "2",
        "-c:a",
        "pcm_s16le",
        str(dst_wav),
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)


def read_wav_float(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as wf:
        assert wf.getnchannels() == 2 and wf.getsampwidth() == 2 and wf.getframerate() == SR
        raw = wf.readframes(wf.getnframes())
    data = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
    return data.reshape(-1, 2)


def write_wav_16bit(path: Path, stereo: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.round(stereo * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def trim_silence(stereo: np.ndarray, threshold_db: float = -48.0) -> np.ndarray:
    """Trim leading and trailing near-silence based on short-window RMS."""
    win = int(0.05 * SR)
    thresh = 10.0 ** (threshold_db / 20.0)
    mono_sq = np.mean(stereo ** 2, axis=1)
    # Moving average RMS over 50 ms
    kernel = np.ones(win, dtype=np.float64) / win
    rms = np.sqrt(np.maximum(np.convolve(mono_sq, kernel, mode="same"), 0.0))
    active = np.flatnonzero(rms > thresh)
    if len(active) == 0:
        return stereo
    start = max(0, int(active[0]))
    end = min(len(stereo), int(active[-1]) + 1)
    return stereo[start:end]


def make_seamless_crossfade_loop(stereo: np.ndarray, fade_sec: float = 4.5) -> np.ndarray:
    """Fold the trailing `fade_sec` into the leading `fade_sec` with equal-power crossfade."""
    n = len(stereo)
    n_fade = min(int(round(fade_sec * SR)), n // 4)
    if n_fade < 1024:
        return stereo

    # Trim intro/outro fades slightly (2.5 s) if track is long enough (> 30 s)
    # so we crossfade inside the steady musical body
    if n > int(35.0 * SR):
        cut = int(2.5 * SR)
        stereo = stereo[cut:-cut]
        n = len(stereo)

    body_len = n - n_fade
    out = stereo[:body_len].copy()

    # Equal-power fade curves: sin/cos preserve constant energy across the seam
    theta = np.linspace(0.0, 0.5 * math.pi, n_fade, endpoint=False)[:, None]
    fade_in = np.sin(theta)
    fade_out = np.cos(theta)

    head = stereo[:n_fade]
    tail = stereo[body_len : body_len + n_fade]
    out[:n_fade] = head * fade_in + tail * fade_out
    return out


def make_bpm_seamless_loop(stereo: np.ndarray, bpm: float, fade_bars: int = 1) -> np.ndarray:
    """Trim into steady body and snap loop length to exact 4-bar phrase multiples for BPM lock."""
    bar_sec = 4.0 * 60.0 / bpm
    phrase_sec = 4.0 * bar_sec
    n = len(stereo)
    if n > int(35.0 * SR):
        # Skip initial 2 bars to enter steady groove, trim trailing 1 bar
        head_cut = int(round(2.0 * bar_sec * SR))
        tail_cut = int(round(1.0 * bar_sec * SR))
        if n - head_cut - tail_cut > int(phrase_sec * 2 * SR):
            stereo = stereo[head_cut : n - tail_cut]
            n = len(stereo)

    n_fade = int(round(fade_bars * bar_sec * SR))
    avail = n - n_fade
    phrases = max(1, int(avail // int(round(phrase_sec * SR))))
    body_len = int(round(phrases * phrase_sec * SR))
    if body_len + n_fade > n:
        phrases = max(1, phrases - 1)
        body_len = int(round(phrases * phrase_sec * SR))
    if body_len < n_fade or body_len + n_fade > n:
        return make_seamless_crossfade_loop(stereo, fade_sec=bar_sec)

    out = stereo[:body_len].copy()
    theta = np.linspace(0.0, 0.5 * math.pi, n_fade, endpoint=False)[:, None]
    fade_in = np.sin(theta)
    fade_out = np.cos(theta)
    head = stereo[:n_fade]
    tail = stereo[body_len : body_len + n_fade]
    out[:n_fade] = head * fade_in + tail * fade_out
    return out


def postprocess_audio(variant: str) -> None:
    cfg = VARIANTS[variant]
    raw_mp3, raw_wav, out_wav, _ = get_paths(variant)
    if not raw_mp3.exists():
        raise FileNotFoundError(f"Raw MP3 not found: {raw_mp3}")

    decode_mp3_to_wav(raw_mp3, raw_wav)
    stereo = read_wav_float(raw_wav)
    orig_sec = len(stereo) / SR

    stereo = trim_silence(stereo, threshold_db=-46.0)
    if "bpm" in cfg:
        looped = make_bpm_seamless_loop(stereo, float(cfg["bpm"]))
    else:
        looped = make_seamless_crossfade_loop(stereo, fade_sec=4.5)

    # Normalize to comfortable BGM loudness
    target_db = float(cfg.get("target_rms_db", "-18.5"))
    rms = float(np.sqrt(np.mean(looped ** 2)))
    if rms > 0.0:
        target_rms = 10.0 ** (target_db / 20.0)
        looped *= target_rms / rms

    peak = float(np.max(np.abs(looped)))
    max_peak = 10.0 ** (-2.0 / 20.0)
    if peak > max_peak:
        looped *= max_peak / peak

    write_wav_16bit(out_wav, looped)

    final_rms = 20.0 * math.log10(max(float(np.sqrt(np.mean(looped ** 2))), 1e-12))
    final_peak = 20.0 * math.log10(max(float(np.max(np.abs(looped))), 1e-12))
    seam_diff = float(np.max(np.abs(looped[0] - looped[-1])))
    dur_sec = len(looped) / SR
    size_mb = os.path.getsize(out_wav) / (1024.0 * 1024.0)

    print(f"[{variant}] Raw duration:  {orig_sec:.2f} s")
    print(f"[{variant}] Looped output: {out_wav}")
    print(f"[{variant}] Loop duration: {dur_sec:.2f} s ({size_mb:.2f} MB)")
    print(f"[{variant}] RMS:           {final_rms:.2f} dBFS | Peak: {final_peak:.2f} dBFS")
    print(f"[{variant}] Seam diff:     {seam_diff:.6f}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--variant", choices=list(VARIANTS.keys()), default="default")
    parser.add_argument("--call-api", action="store_true", help="Call Lyria 3.5 API and save raw MP3")
    parser.add_argument("--postprocess", action="store_true", help="Convert raw MP3 to seamless loop WAV")
    parser.add_argument("--image", action="append", default=[], help="Reference image path(s) for Lyria")
    args = parser.parse_args()

    if not args.call_api and not args.postprocess:
        args.call_api = True
        args.postprocess = True

    if args.call_api:
        if args.image:
            img_paths = [Path(p) for p in args.image]
        elif VARIANTS[args.variant].get("no_image"):
            img_paths = []
        else:
            img_paths = DEFAULT_SCREENSHOTS
        call_lyria_api(img_paths, args.variant)
    if args.postprocess:
        postprocess_audio(args.variant)


if __name__ == "__main__":
    main()
