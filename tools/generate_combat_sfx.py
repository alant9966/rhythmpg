"""Deterministic original combat sweeteners. Regenerate with Python standard library."""
import math, random, wave, struct
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1] / "audio" / "combat_fx"
RATE = 22050
RECIPES = {"strike": (.24, 95), "magic": (.48, 440), "thunder": (.48, 65), "guard": (.32, 660), "heal": (.55, 523.25), "charge": (.55, 110), "critical": (.38, 330), "finale": (.7, 82.4)}
def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    for name, (duration, frequency) in RECIPES.items():
        rng = random.Random(name)
        samples = []
        phase = 0.0
        low = 0.0
        for index in range(int(RATE * duration)):
            t = index / RATE
            u = t / duration
            attack = min(1, t / .008)
            envelope = attack * (1-u)**2
            noise = rng.uniform(-1, 1)
            low = .88 * low + .12 * noise
            f = frequency * (1 + .8 * u if name in ("heal", "charge", "magic") else 1 + 2 * math.exp(-30*t))
            phase += math.tau * f / RATE
            tonal = math.sin(phase) + .3 * math.sin(phase * 1.5) + .15 * math.sin(phase * 2)
            if name in ("strike", "thunder", "finale"):
                value = .65 * tonal + 2 * low + noise * math.exp(-45*t) * .3
            elif name == "charge":
                envelope = attack * math.sin(math.pi*u)**1.5
                value = .25 * tonal + low * 3
            else:
                value = .5 * tonal + .12 * noise * math.exp(-60*t)
            samples.append(value * envelope)
        peak = max(abs(v) for v in samples)
        payload = b"".join(struct.pack("<h", round(v / peak * .65 * 32767)) for v in samples)
        with wave.open(str(ROOT / (name + ".wav")), "wb") as output:
            output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            output.writeframes(payload)
if __name__ == "__main__": main()
