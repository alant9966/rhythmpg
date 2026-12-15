extends RefCounted
## Six variations per instrument and tier. Patterns use beats; profiles choose their real tempo.
const Difficulty = preload("res://combat/skill_rhythm.gd")
const CircleLayout = preload("res://rhythm/circle_layout.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Timing = preload("res://rhythm/rhythm_timing.gd")
const BEAT := 0.5
const LEAD := Timing.SOURCE_PICKUP
const ADVANCED_GUITAR = preload("res://rhythm/advanced_strums.gd").PATTERNS
const GUITAR := [
	{"name": "Island strum", "beats": [0, 1, 1.5, 2.5, 3, 3.5], "directions": [1, 1, -1, -1, 1, -1]},
	{"name": "March lift", "beats": [0, 0.5, 1, 2, 3, 3.5], "directions": [1, -1, 1, 1, 1, -1]},
	{"name": "Alternating eighths", "beats": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], "directions": [1, -1, 1, -1, 1, -1, 1, -1]},
	{"name": "Folk strum", "beats": [0, 1, 1.5, 2, 3, 3.5], "directions": [1, 1, -1, 1, 1, -1]},
	{"name": "Offbeat lift", "beats": [0, 1.5, 2, 2.5, 3, 3.5], "directions": [1, -1, 1, -1, 1, -1]},
	{"name": "Backbeat strum", "beats": [0, 0.5, 1, 2, 2.5, 3.5], "directions": [1, -1, 1, 1, -1, -1]},
]
# Entries: beat, lane, hold seconds. Holds finish before the bar ends.
const PIANO := [
	{"name": "Rising phrase", "notes": [[0, 0, 0], [0.5, 1, 0], [1, 2, 0], [1.5, 3, 0], [2, 0, 0], [2, 2, 0], [3, 1, 0.35], [3, 3, 0.35]]},
	{"name": "Falling phrase", "notes": [[0, 3, 0], [0.5, 2, 0], [1, 1, 0], [1.5, 0, 0], [2, 1, 0], [2, 3, 0], [3, 0, 0.35], [3, 2, 0.35]]},
	{"name": "Chord pulse", "notes": [[0, 0, 0], [0.5, 2, 0], [1, 1, 0], [1, 3, 0], [2, 0, 0], [2, 3, 0], [3, 1, 0.35], [3, 2, 0.35]]},
	{"name": "Broken arpeggio", "notes": [[0, 0, 0], [0.5, 2, 0], [1, 1, 0], [1.5, 3, 0], [2, 2, 0], [2.5, 1, 0], [3, 0, 0], [3.5, 3, 0]]},
	{"name": "Syncopated answer", "notes": [[0, 1, 0], [0.5, 2, 0], [1.5, 0, 0], [2, 3, 0], [2.5, 2, 0], [3, 0, 0.35], [3, 2, 0.35]]},
	{"name": "Echo phrase", "notes": [[0, 0, 0], [0.5, 0, 0], [1, 3, 0], [1.5, 3, 0], [2, 1, 0], [2, 2, 0], [3, 0, 0.35], [3, 3, 0.35]]},
]
const TIMPANI := [
	{"name": "Crescent", "beats": [0.0, 0.75, 1.5, 2.25, 3.0, 3.5], "points": [Vector2(0.15, 0.4), Vector2(0.32, 0.22), Vector2(0.53, 0.28), Vector2(0.76, 0.46), Vector2(0.66, 0.75), Vector2(0.4, 0.7)]},
	{"name": "Zigzag", "beats": [0.0, 0.5, 1.25, 2.0, 2.75, 3.5], "points": [Vector2(0.18, 0.27), Vector2(0.35, 0.72), Vector2(0.5, 0.27), Vector2(0.68, 0.72), Vector2(0.83, 0.3), Vector2(0.65, 0.3)]},
	{"name": "Drum triangle", "beats": [0.0, 0.5, 1.0, 2.0, 2.5, 3.0], "points": [Vector2(0.25, 0.68), Vector2(0.5, 0.25), Vector2(0.75, 0.68), Vector2(0.25, 0.68), Vector2(0.5, 0.25), Vector2(0.75, 0.68)]},
	{"name": "Orbit", "beats": [0.0, 0.75, 1.5, 2.0, 2.75, 3.5], "points": [Vector2(0.2, 0.5), Vector2(0.34, 0.23), Vector2(0.66, 0.23), Vector2(0.8, 0.5), Vector2(0.66, 0.77), Vector2(0.4, 0.77)]},
	{"name": "Crossing beat", "beats": [0.0, 0.5, 1.5, 2.0, 2.5, 3.5], "points": [Vector2(0.2, 0.25), Vector2(0.44, 0.5), Vector2(0.75, 0.72), Vector2(0.75, 0.25), Vector2(0.48, 0.5), Vector2(0.22, 0.72)]},
	{"name": "Rolling wave", "beats": [0.0, 0.75, 1.25, 2.0, 3.0, 3.5], "points": [Vector2(0.15, 0.5), Vector2(0.3, 0.3), Vector2(0.46, 0.6), Vector2(0.62, 0.35), Vector2(0.8, 0.65), Vector2(0.82, 0.3)]},
]

# A simple guitar still varies its rests and occasional upstroke, without dense runs.
const SIMPLE_GUITAR := [
	[0.0, 1.0, 2.0, 3.0], [0.0, 1.0, 2.5, 3.0],
	[0.0, 1.5, 2.0, 3.0], [0.0, 1.0, 2.0, 3.5],
	[0.0, 0.5, 2.0, 3.0], [0.0, 1.0, 2.0, 2.5],
]
const SIMPLE_PIANO := [
	[0, 1, 2, 3], [3, 2, 1, 0], [0, 2, 1, 3],
	[1, 3, 0, 2], [0, 1, 0, 2], [3, 2, 3, 1],
]

static func count(mode: String) -> int:
	return TIMPANI.size() if mode == "timpani" else (GUITAR.size() if mode == "guitar" else PIANO.size())

static func pattern_name(mode: String, variation: int, tier: String = "standard") -> String:
	var base: String = (TIMPANI if mode == "timpani" else (GUITAR if mode == "guitar" else PIANO))[posmod(variation, count(mode))].name
	if mode == "guitar" and tier == "advanced":
		base = ADVANCED_GUITAR[posmod(variation, ADVANCED_GUITAR.size())].name
	return "%s · %s" % [Difficulty.for_tier(tier).title, base]

# Convert a tier's musical beats into the same elapsed seconds heard in its backing track.
# The optional tier preserves the old standard chart API used by the practice host.
static func chart(mode: String, mask: int, variation: int, tier: String = "standard") -> Array[Dictionary]:
	var profile := Difficulty.for_tier(tier)
	var notes: Array[Dictionary] = []
	variation = posmod(variation, count(mode))
	if mode == "timpani":
		var beats: Array = [0, 1, 2, 3] if tier == "simple" or tier == "advanced" else [0, .8, 1.6, 2.4, 3.2]
		for bar in range(int(profile.beats / 4)):
			for index in range(beats.size()):
				var point: Vector2 = TIMPANI[variation].points[(index + bar) % 6]
				notes.append(_note(profile, bar * 4 + beats[index], 1, 0, 0, point))
		return CircleLayout.arrange(notes, Circles.COMBAT_AREA)
	if tier == "simple":
		for index in range(4):
			if mode == "guitar":
				var beat: float = SIMPLE_GUITAR[variation][index]
				notes.append(_note(profile, beat, mask, 0, 1 if is_equal_approx(beat, floorf(beat)) else -1))
			elif mode == "piano":
				notes.append(_note(profile, index, 1 << int(SIMPLE_PIANO[variation][index])))
			else:
				var selected := [0, 1, 3, 5] if variation == 3 else [0, 2, 3, 5]
				var point: Vector2 = TIMPANI[variation].points[selected[index]]
				# Keep the easiest pointer movements near the centre of the playfield.
				point = Vector2(0.5, 0.5) + (point - Vector2(0.5, 0.5)) * 0.65
				notes.append(_note(profile, index, 1, 0, 0, point))
		return CircleLayout.arrange(notes, Circles.COMBAT_AREA) if mode == "timpani" else notes
	for bar in range(int(profile.beats / 4)):
		var offset := bar * 4.0
		var next := (variation + bar) % count(mode)
		if mode == "guitar":
			var pattern: Dictionary = (ADVANCED_GUITAR if tier == "advanced" else GUITAR)[next]
			for index in range(pattern.beats.size()):
				notes.append(_note(profile, offset + pattern.beats[index], mask, 0, pattern.directions[index]))
		elif mode == "piano":
			for item in PIANO[next].notes:
				# Existing sustain lengths were authored at 120 BPM; retain their beat length.
				notes.append(_note(profile, offset + item[0], 1 << int(item[1]), float(item[2]) / BEAT))
		else:
			var pattern: Dictionary = TIMPANI[variation]
			for index in range(pattern.beats.size()):
				# The advanced second bar retraces the path, avoiding an unfair jump at the join.
				var point: Vector2 = pattern.points[index if bar % 2 == 0 else pattern.points.size() - 1 - index]
				notes.append(_note(profile, offset + pattern.beats[index], 1, 0, 0, point))
	return CircleLayout.arrange(notes, Circles.COMBAT_AREA) if mode == "timpani" else notes

static func _note(profile: Resource, beat: float, mask: int, hold_beats: float = 0.0, direction: int = 0, point: Vector2 = Vector2.ZERO) -> Dictionary:
	var seconds_per_beat := 60.0 / float(profile.bpm)
	return {"time": Difficulty.lead_seconds(profile) + beat * seconds_per_beat, "mask": mask,
		"duration": hold_beats * seconds_per_beat, "direction": direction, "position": point}
