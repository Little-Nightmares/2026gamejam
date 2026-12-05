"""Condition the 46 supplied PCM effects using only the Python standard library.

Usage: python tools/audio/import_sfx_pack.py --source <downloaded WAV directory>
       python tools/audio/import_sfx_pack.py --check
The manifest stores source hashes and trim decisions, never source audio copies.
"""

import argparse
import hashlib
import json
import math
from pathlib import Path
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
CONFIG = Path(__file__).with_name("sfx_pack.json")
MANIFEST = ROOT / "audio/sfx/pack_manifest.json"
TARGETS = {"ui": -9.0, "sfx": -4.0, "mg": -4.0, "move": -4.0, "climax": -1.5}


def db(value):
    return 20 * math.log10(max(value, 1e-12))


def read_pcm(path):
    with wave.open(str(path), "rb") as stream:
        if stream.getsampwidth() != 2 or stream.getcomptype() != "NONE":
            raise ValueError(f"Expected 16-bit PCM: {path.name}")
        rate, channels = stream.getframerate(), stream.getnchannels()
        data = stream.readframes(stream.getnframes())
    return rate, channels, [v[0] / 32768.0 for v in struct.iter_unpack("<h", data)]


def frame_peaks(samples, channels):
    return [max(abs(v) for v in samples[i:i + channels]) for i in range(0, len(samples), channels)]


def leading_seconds(samples, channels, rate):
    peaks = frame_peaks(samples, channels)
    threshold = max(0.015, max(peaks, default=0.0) * 0.05)
    return next((i / rate for i, value in enumerate(peaks) if value >= threshold), len(peaks) / rate)


def condition(source, item):
    rate, channels, samples = read_pcm(source)
    if (rate, channels) != (44100, 2):
        raise ValueError(f"Expected 44100 Hz stereo source: {source.name}")
    peaks = frame_peaks(samples, channels)
    peak = max(peaks)
    threshold = max(0.015, peak * 0.05)
    window = round(rate * 0.010)
    envelope = [max(peaks[i:i + window]) for i in range(0, len(peaks), window)]
    active = [i for i, value in enumerate(envelope) if value >= threshold]
    if not active:
        raise ValueError(f"No active sound at specified threshold: {source.name}")
    next_event_frame = len(peaks)
    if item.get("single_event", False):
        # A short key action must not retain several repeated generated strikes.
        # Split at >=20 ms quiet gaps, then take the first substantial event
        # (discard faint incidental handling before the actual tap/impact).
        event_threshold = max(threshold, peak * 0.12)
        active = [i for i, value in enumerate(envelope) if value >= event_threshold]
        groups = [[active[0]]]
        for index in active[1:]:
            if index - groups[-1][-1] > 2:
                groups.append([])
            groups[-1].append(index)
        substantial = [i for i, group in enumerate(groups) if max(envelope[j] for j in group) >= peak * 0.25]
        selected = substantial[0] if substantial else 0
        active = groups[selected]
        if selected + 1 < len(groups):
            next_event_frame = max(0, groups[selected + 1][0] * window - round(rate * 0.004))
    # Refine within the active 10 ms windows, so retained pre-roll is truly 12 ms.
    first_window, last_window = active[0] * window, active[-1] * window
    first = next(i for i in range(first_window, min(first_window + window, len(peaks))) if peaks[i] >= threshold)
    last = max(i for i in range(last_window, min(last_window + window, len(peaks))) if peaks[i] >= threshold)
    start = max(0, first - round(rate * 0.012))
    tail_pad = 0.20 if item["group"] == "climax" or item["max_dur"] >= 2.2 else 0.08
    duration_limit = min(item["max_dur"], item.get("single_max_dur", item["max_dur"]))
    end = min(len(peaks), last + round(rate * tail_pad), start + round(rate * duration_limit), next_event_frame)
    values = samples[start * channels:end * channels]
    frames = end - start
    fade_in, fade_out = round(rate * 0.004), round(rate * 0.028)
    for i in range(frames):
        fade = min(1.0, i / max(1, fade_in), (frames - 1 - i) / max(1, fade_out))
        for channel in range(channels):
            values[i * channels + channel] *= fade
    target_db = TARGETS[item["group"]]
    faded_peak = max(abs(value) for value in values)
    gain_db = min(22.0, target_db - db(faded_peak))
    gain = 10 ** (gain_db / 20)
    integers = [max(-32767, min(32767, round(value * gain * 32768))) for value in values]
    data = b"".join(struct.pack("<h", value) for value in integers)
    target = ROOT / item["path"]
    target.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(target), "wb") as output:
        output.setparams((channels, 2, rate, 0, "NONE", "not compressed"))
        output.writeframes(data)
    actual = [value / 32768.0 for value in integers]
    return dict(cue=item["cue"], path=item["path"], source_name=source.name,
                source_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),
                output_sha256=hashlib.sha256(target.read_bytes()).hexdigest(),
                original_seconds=len(peaks) / rate, trim_start_seconds=start / rate,
                duration_seconds=frames / rate, original_peak_db=db(peak),
                peak_db=db(max(abs(v) for v in actual)), target_peak_db=target_db,
                gain_db=gain_db, leading_seconds=leading_seconds(actual, channels, rate),
                single_event=item.get("single_event", False),
                tail_pad_seconds=tail_pad, channels=channels, sample_rate=rate)


def check_pack(items, report):
    if len(items) != 46 or len(report) != 46:
        raise ValueError("Expected exactly 46 mapped effects")
    if len({item["path"] for item in items}) != 46 or len({row["source_sha256"] for row in report}) != 46:
        raise ValueError("The effect mapping must be one-to-one")
    by_cue = {row["cue"]: row for row in report}
    for item in items:
        row = by_cue[item["cue"]]
        path = ROOT / item["path"]
        rate, channels, samples = read_pcm(path)
        lead = leading_seconds(samples, channels, rate)
        duration = len(samples) / channels / rate
        limit = min(item["max_dur"], item.get("single_max_dur", item["max_dur"]))
        if (rate, channels) != (44100, 2):
            raise ValueError(f"Unexpected output format: {path.name}")
        if not samples or duration > limit + 1 / rate or lead > 0.020:
            raise ValueError(f"Bad duration or leading silence: {path.name} ({lead:.4f}s)")
        if max(abs(v) for v in samples) >= 32767 / 32768:
            raise ValueError(f"Clipping: {path.name}")
        if hashlib.sha256(path.read_bytes()).hexdigest() != row["output_sha256"]:
            raise ValueError(f"Changed conditioned file: {path.name}")
        if row["gain_db"] > 22.0001:
            raise ValueError(f"Excess gain: {path.name}")
        actual_peak_db = db(max(abs(v) for v in samples))
        if row["gain_db"] < 21.999 and abs(actual_peak_db - TARGETS[item["group"]]) > 0.02:
            raise ValueError(f"Wrong normalized peak: {path.name}")
        if samples[0] != 0 or samples[-1] != 0:
            raise ValueError(f"Unfaded boundary: {path.name}")
    print(f"SFX_PACK_RESULT files=46 failures=0 max_lead={max(row['leading_seconds'] for row in report):.4f}s")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    items = json.loads(CONFIG.read_text(encoding="utf-8"))
    if args.check:
        report = json.loads(MANIFEST.read_text(encoding="utf-8"))["files"]
    else:
        if args.source is None:
            parser.error("--source is required when importing")
        sources = list(args.source.glob("*.wav"))
        matches = []
        for item in items:
            found = [path for path in sources if path.name.startswith(item["source_prefix"])]
            if len(found) != 1:
                raise ValueError(f"Expected one source for {item['cue']}, found {len(found)}")
            matches.append(found[0])
        if len(set(matches)) != 46:
            raise ValueError("Each source must map to exactly one output")
        report = []
        for item, source in zip(items, matches):
            row = condition(source, item)
            report.append(row)
            print(f"{row['cue']:20s} {row['original_seconds']:.2f}s -> {row['duration_seconds']:.3f}s | "
                  f"{row['original_peak_db']:.1f} -> {row['peak_db']:.1f} dBFS")
        MANIFEST.write_text(json.dumps({"version": 1, "files": report}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    check_pack(items, report)
    for stem, seconds in [("thunder_distant_rumble",4.8),("thunder_crack_close",3.6),("rain_storm_loop",12.0)]:
        path=ROOT / "audio/sfx" / (stem+".wav")
        rate, channels, samples=read_pcm(path)
        assert rate==44100 and channels==2 and abs(len(samples)/rate/channels-seconds)<0.001
        assert 0.01<max(map(abs,samples))<0.6 and samples[0]==samples[-1]==0
        assert Path(str(path)+".import").exists()
    print("STORM_SFX_RESULT files=3 failures=0")


if __name__ == "__main__":
    main()
