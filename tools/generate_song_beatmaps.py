"""Rebuild the editable boss song charts (Python standard library only).

These are deterministic rhythmic arrangements on the songs' 110/90 BPM grids,
not transcriptions of their instrumental melodies. Runtime reads the .tres files.
"""
from pathlib import Path
import math
import json

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "combat" / "beatmaps"
BARS = 32
GUITAR_OFFBEATS = [(1.5, 3.5), (0.5, 2.5), (0.5, 1.5, 3.5), (1.5, 2.5), (0.5, 3.5), (2.5, 3.5)]
SIMPLE_GUITAR = [(0, 1, 2, 3), (0, 1, 2.5, 3), (0, 1.5, 2, 3), (0, 1, 2, 3.5), (0, 0.5, 2, 3), (0, 1, 2, 2.5)]
PIANO_LANES = [(0, 1, 2, 3), (3, 2, 1, 0), (0, 2, 1, 3), (1, 3, 0, 2), (2, 0, 3, 1), (3, 1, 2, 0)]
ADVANCED_GUITAR = [
    {"name": "Heavy downstrokes", "beats": [0, 1, 2, 3], "directions": [1, 1, 1, -1]},
    {"name": "Upstroke pickup", "beats": [0, 0.5, 1, 1.5, 2.5, 3, 3.5], "directions": [-1, -1, 1, -1, -1, 1, 1]},
    {"name": "Held back answer", "beats": [0, 0.5, 1.5, 2, 3, 3.5], "directions": [1, 1, -1, -1, 1, -1]},
    {"name": "Double strum run", "beats": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], "directions": [1, 1, -1, -1, 1, -1, -1, 1]},
    {"name": "Breathing space", "beats": [0, 1.5, 2, 3, 3.5], "directions": [-1, -1, 1, 1, -1]},
    {"name": "Driving reply", "beats": [0, 0.5, 1, 2, 2.5, 3, 3.5], "directions": [1, -1, -1, 1, 1, -1, -1]},
]


def entry(beat, mask=1, direction=0, hold=0.0, position=None, difficulty=0, max_difficulty=None):
    values = [f'"beat": {beat:.2f}', f'"mask": {mask}', f'"difficulty": {difficulty}']
    if direction:
        values.append(f'"direction": {direction}')
    if hold:
        values.append(f'"hold_beats": {hold:.2f}')
    if position:
        values.append(f'"position": Vector2({position[0]:.5f}, {position[1]:.5f})')
    if max_difficulty is not None:
        values.append(f'"max_difficulty": {max_difficulty}')
    return "{ " + ", ".join(values) + " }"


def build(mode, song="warden", joint=False):
    notes = []
    bars = {"warden": BARS, "witch": 28, "king": 48, "executioner": 21}[song]
    for bar in range(bars):
        section = bar // 8
        pattern = (bar + section * 2 + {"warden": 0, "witch": 3, "king": 5, "executioner": 2}[song]) % 6
        if mode == "timpani" or joint:
            if joint:
                onsets = [0, .5, .75, 1, 1.5, 2, 2.5, 2.75, 3, 3.5] if mode == "guitar" else ([n / 2 for n in range(8)] if mode == "piano" else [0, .5, 1.25, 2, 2.5, 3.25])
                rows = []
                for index, local in enumerate(onsets):
                    beat = bar * 4 + local
                    angle = (bar / 10 + index / 8) * math.tau
                    rows.append(entry(beat, mask=1 << ((index + pattern) % 4) if mode == "piano" else 1, direction=([1, 1, -1, -1, 1, -1][(index + pattern) % 6] if mode == "guitar" else 0), position=(.5 + .33 * math.cos(angle), .5 + .33 * math.sin(angle)) if mode == "timpani" else None, difficulty=2))
                    if mode == "piano" and index in (1, 3, 5):
                        rows.append(entry(beat, mask=1 << ((index + pattern + 2) % 4), difficulty=2))
                notes.extend(rows)
            else:
                for tier, onsets in enumerate([[0, 1, 2, 3], [0, .75, 1.5, 2.5, 3.25], [0, .75, 1.5, 2.25, 3.25]]):
                    for index, local in enumerate(onsets):
                        angle = (bar / 10 + index / 8 + pattern / 6) * math.tau
                        notes.append(entry(bar * 4 + local, position=(.5 + .30 * math.cos(angle), .5 + .30 * math.sin(angle)), difficulty=tier, max_difficulty=tier))
                notes[-14:] = sorted(notes[-14:], key=lambda row: float(row.split('"beat": ')[1].split(',')[0]))
            continue
        if mode == "guitar":
            # Keep simple/standard exactly as authored. Advanced replaces those
            # heads so it can have rests, rather than adding notes to a full grid.
            rows = []
            for half in range(8):
                difficulty = 0 if half / 2 in SIMPLE_GUITAR[pattern] else (1 if half % 2 == 0 or half / 2 in GUITAR_OFFBEATS[pattern] else 2)
                if song == "executioner" and pattern == 4 and half == 6:
                    difficulty = 1
                if difficulty <= 1:
                    beat = bar * 4 + half / 2
                    rows.append((beat, entry(beat, direction=1 if half % 2 == 0 else -1,
                                             difficulty=difficulty, max_difficulty=1)))
            phrase = ADVANCED_GUITAR[pattern]
            if song == "executioner" and pattern in (1, 3, 5):
                phrase = {"beats": [0, 0.5, 0.75, 1, 2, 2.5, 3, 3.25, 3.5],
                          "directions": [1, 1, -1, -1, 1, -1, -1, 1, 1]}
            for onset, direction in zip(phrase["beats"], phrase["directions"]):
                beat = bar * 4 + onset
                rows.append((beat, entry(beat, direction=direction, difficulty=2)))
            notes.extend(note for _, note in sorted(rows, key=lambda row: row[0]))
            continue
        for half in range(8):
            beat = bar * 4 + half / 2
            if mode == "piano":
                lanes = PIANO_LANES[pattern]
                lane = (lanes[half // 2] + section + {"warden": 0, "witch": 1, "king": 2, "executioner": 3}[song]) % 4
                if half % 2:
                    lane = (lane + 1 + bar % 2) % 4
                difficulty = 0 if half % 2 == 0 else (1 if half in ([1, 5] if bar % 2 else [1, 3]) else 2)
                if song == "executioner":
                    difficulty = 0 if half / 2 in SIMPLE_GUITAR[pattern] else max(1, difficulty)
                    if pattern == 4 and half == 6:
                        difficulty = 1
                hold = 0.65 if half == 6 and bar % 3 != 1 else 0.0
                notes.append(entry(beat, mask=1 << lane, hold=hold, difficulty=difficulty))
                if half == 4 or (half == 6 and bar % 2 == 0):
                    notes.append(entry(beat, mask=1 << ((lane + 2) % 4), hold=hold, difficulty=1))
    return ('[gd_resource type="Resource" format=3]\n\n'
            '[ext_resource type="Script" path="res://combat/song_beatmap.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\n'
            f'instrument = "{mode}"\nnotes = Array[Dictionary]([\n' + ',\n'.join(notes) + '\n])\n')


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    # One authored phrase set is shared by song charts and standalone combat.
    patterns_path = ROOT / "rhythm" / "advanced_strums.gd"
    patterns_path.write_text('extends RefCounted\n'
                             '## Generated by tools/generate_song_beatmaps.py; edit ADVANCED_GUITAR there.\n'
                             'const PATTERNS := ' + json.dumps(ADVANCED_GUITAR, indent=4) + '\n',
                             encoding="utf-8", newline="\n")
    for song in ("warden", "witch", "king", "executioner"):
        for mode in ("guitar", "piano", "timpani"):
            path = DEST / f"{song}_{mode}.tres"
            path.write_text(build(mode, song), encoding="utf-8", newline="\n")
            print(path.relative_to(ROOT))
    for mode in ("guitar", "piano", "timpani"):
        (DEST / f"executioner_joint_{mode}.tres").write_text(build(mode, "executioner", joint=True), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
