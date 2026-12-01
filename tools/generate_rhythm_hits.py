"""Generate quiet original percussion hits and a silent audio clock; no BGM edits."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "audio" / "rhythm"


def write(name, values):
    with wave.open(str(OUT / name), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(b"".join(struct.pack("<h", round(max(-1, min(1, value)) * 32767)) for value in values))


def generate():
    OUT.mkdir(parents=True, exist_ok=True)
    for index, (name, duration, decay) in enumerate([
        ("soft_tick", 0.045, 105), ("soft_rim", 0.050, 90),
        ("soft_brush", 0.065, 65), ("soft_clap", 0.060, 75),
    ]):
        rng = random.Random(410 + index)
        values = []
        low = 0.0
        for sample in range(round(duration * RATE)):
            time = sample / RATE
            noise = rng.uniform(-1, 1)
            low = low * 0.68 + noise * 0.32
            # Short filtered noise transients, without sustained instrument pitches.
            attack = min(1, time / 0.0015)
            envelope = attack * math.exp(-time * decay) * max(0, 1 - time / duration)
            values.append((noise * 0.35 + low * 0.65) * envelope)
        peak = max(abs(value) for value in values)
        write(name + ".wav", [value * 0.28 / peak for value in values])
    write("timing_silence.wav", [0.0] * (RATE * 24))


if __name__ == "__main__":
    generate()
