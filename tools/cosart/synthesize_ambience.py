"""Rebuild the original procedural sound beds and cues for the V3.3 journey."""

from math import exp, pi, sin, tanh
from pathlib import Path
from random import Random
from struct import pack
from wave import open as wav_open
import json

ROOT = Path(__file__).resolve().parents[2] / "audio" / "journey"
RATE = 22050


def tone(hz, time):
    return sin(2 * pi * hz * time)


def render(name, duration, frequency, gain, loop=False, seed=8):
    manifest = ROOT.parent / "sfx/pack_manifest.json"
    if manifest.exists():
        formal = {row["path"] for row in json.loads(manifest.read_text(encoding="utf-8"))["files"]}
        if "audio/journey/" + name + ".wav" in formal:
            print("Keep formal SFX:", name)
            return
    rng = Random(seed)
    samples = bytearray()
    rumble = hiss = 0.0
    for index in range(round(RATE * duration)):
        time = index / RATE
        white = rng.uniform(-1, 1)
        rumble = 0.995 * rumble + 0.005 * white
        hiss = 0.72 * hiss + 0.28 * white
        breath = 0.51 + 0.32 * tone(0.73, time) + 0.17 * tone(1.36, time)
        if name == "bridge_traffic":
            plume = exp(-((time % 3.85 - 2.1) / 0.67) ** 2)
            signal = plume * (0.39 * hiss + 2.6 * rumble + 0.12 * tone(48, time))
        elif name == "ferry_diesel":
            engine = (0.58 + 0.42 * tone(5.4, time)) * (0.52 * tone(48, time) + 0.18 * tone(96, time))
            signal = engine + 2.1 * rumble + breath * 0.20 * hiss
        elif name == "frying":
            signal = 0.50 * hiss + (white if white > 0.97 else 0) * breath
        elif name == "paper":
            signal = hiss * (exp(-((time % 1.4 - 0.25) / 0.15) ** 2) + 0.42 * breath)
        elif name == "river_lap":
            wave = 0.46 + 0.51 * tone(0.48, time)
            signal = (0.41 * hiss + 3.6 * rumble) * wave
        elif name == "future_harbor":
            gliding = 0.22 + 0.54 * exp(-((time % 4.7 - 2.5) / 0.75) ** 2)
            signal = gliding * (tone(59, time) * 0.13 + tone(77, time) * 0.09 + 1.4 * rumble)
        elif name == "chisel":
            signal = exp(-25 * time) * (white * 0.57 + tone(frequency, time) * 0.46)
        elif name == "splash":
            signal = exp(-9 * time) * (hiss * 0.68 + tone(frequency, time + 0.02 * time * time) * 0.23)
        else:
            signal = tone(frequency, time) * 0.43 + tone(frequency * 1.51, time) * 0.12 + rumble * 0.61
            if name == "alarm":
                signal *= 0.5 + 0.5 * tone(2.6, time)
        attack = 0.17 if loop else 0.01
        envelope = max(0.0, min(1.0, time / attack, (duration - time) / (0.28 if loop else duration * 0.66)))
        samples.extend(pack("<h", round(32767 * tanh(signal * gain * envelope))))
    with wav_open(str(ROOT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(samples)


def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    for index, (name, gain) in enumerate([
        ("bridge_traffic", 0.66), ("ferry_diesel", 0.47), ("frying", 0.59),
        ("paper", 0.51), ("river_lap", 0.64), ("future_harbor", 0.65),
    ]):
        render(name, 9.0, 0, gain, loop=True, seed=7 + index)
    for name, duration, hz, gain in [
        ("chisel", 0.35, 318, 0.64), ("horn", 1.10, 131, 0.62),
        ("alarm", 1.33, 324, 0.53), ("lamp_on", 0.65, 587, 0.41),
        ("splash", 0.53, 73, 0.57), ("gaze", 1.0, 426, 0.39),
    ]:
        render(name, duration, hz, gain)


if __name__ == "__main__":
    main()
