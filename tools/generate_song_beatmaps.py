"""Rebuild the editable boss song charts (Python standard library only).

These are deterministic rhythmic arrangements on the songs' 110/90 BPM grids,
not transcriptions of its instrumental melodies. Runtime reads the .tres files.
"""
from pathlib import Path
import math

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "combat" / "beatmaps"
BARS = 32
GUITAR_OFFBEATS = [(1.5, 3.5), (0.5, 2.5), (0.5, 1.5, 3.5), (1.5, 2.5), (0.5, 3.5), (2.5, 3.5)]
SIMPLE_GUITAR = [(0, 1, 2, 3), (0, 1, 2.5, 3), (0, 1.5, 2, 3), (0, 1, 2, 3.5), (0, 0.5, 2, 3), (0, 1, 2, 2.5)]
PIANO_LANES = [(0, 1, 2, 3), (3, 2, 1, 0), (0, 2, 1, 3), (1, 3, 0, 2), (2, 0, 3, 1), (3, 1, 2, 0)]


def entry(beat, mask=1, direction=0, hold=0.0, position=None, difficulty=0):
    values = [f'"beat": {beat:.2f}', f'"mask": {mask}', f'"difficulty": {difficulty}']
    if direction:
        values.append(f'"direction": {direction}')
    if hold:
        values.append(f'"hold_beats": {hold:.2f}')
    if position:
        values.append(f'"position": Vector2({position[0]:.5f}, {position[1]:.5f})')
    return "{ " + ", ".join(values) + " }"


def build(mode, song="warden"):
    notes = []
    bars = BARS if song == "warden" else 28
    for bar in range(bars):
        section = bar // 8
        pattern = (bar + section * 2 + (3 if song == "witch" else 0)) % 6
        for half in range(8):
            beat = bar * 4 + half / 2
            if mode == "guitar":
                difficulty = 0 if half / 2 in SIMPLE_GUITAR[pattern] else (1 if half % 2 == 0 or half / 2 in GUITAR_OFFBEATS[pattern] else 2)
                notes.append(entry(beat, direction=1 if half % 2 == 0 else -1, difficulty=difficulty))
            elif mode == "piano":
                lanes = PIANO_LANES[pattern]
                lane = (lanes[half // 2] + section + (1 if song == "witch" else 0)) % 4
                if half % 2:
                    lane = (lane + 1 + bar % 2) % 4
                difficulty = 0 if half % 2 == 0 else (1 if half in ([1, 5] if bar % 2 else [1, 3]) else 2)
                hold = 0.65 if half == 6 and bar % 3 != 1 else 0.0
                notes.append(entry(beat, mask=1 << lane, hold=hold, difficulty=difficulty))
                if half == 4 or (half == 6 and bar % 2 == 0):
                    notes.append(entry(beat, mask=1 << ((lane + 2) % 4), hold=hold, difficulty=1))
            else:
                # CircleStrike stays deliberately easier than the keyboard games:
                # two simple targets or four standard/advanced targets per bar,
                # no eighth-note streams, and a compact, slowly moving path.
                if half % 2:
                    continue
                difficulty = 0 if half % 4 == 0 else 1
                angle = (half / 12 + bar / 12 + (0.25 if song == "witch" else 0)) * math.tau
                point = (0.5 + 0.20 * math.cos(angle), 0.5 + 0.20 * math.sin(angle))
                notes.append(entry(beat, position=point, difficulty=difficulty))
    return ('[gd_resource type="Resource" format=3]\n\n'
            '[ext_resource type="Script" path="res://combat/song_beatmap.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\n'
            f'instrument = "{mode}"\nnotes = Array[Dictionary]([\n' + ',\n'.join(notes) + '\n])\n')


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    for song in ("warden", "witch"):
        for mode in ("guitar", "piano", "timpani"):
            path = DEST / f"{song}_{mode}.tres"
            path.write_text(build(mode, song), encoding="utf-8", newline="\n")
            print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
