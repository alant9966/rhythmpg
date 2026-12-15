extends RefCounted
## Persistent CircleStrike authoring limits. Apply to every future song/practice map.
const Layout = preload("res://rhythm/circle_layout.gd")
const MIN_INTERVAL_SECONDS := 0.4
const MAX_JUMP_PIXELS := 220.0
const POSITION_SPREAD := 0.8

static func relax(source: Array[Dictionary], area: Rect2, approach_seconds: float = 1.5) -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	for original in source:
		if not notes.is_empty() and original.time - notes.back().time < MIN_INTERVAL_SECONDS - 0.000001:
			continue
		var note: Dictionary = original.duplicate(true)
		note.position = Vector2(0.5, 0.5) + (Vector2(note.position) - Vector2(0.5, 0.5)) * POSITION_SPREAD
		notes.append(note)
	return Layout.arrange(notes, area, MAX_JUMP_PIXELS, approach_seconds)
