extends RefCounted
## Place targets in separate slots while they can be visible together, even across bars.
const Circles = preload("res://rhythm/circle_visuals.gd")
const Session = preload("res://rhythm/rhythm_session.gd")

static func arrange(notes: Array[Dictionary], area: Rect2, maximum_jump: float = INF, approach_seconds: float = Circles.APPROACH) -> Array[Dictionary]:
	var slots: Array[Vector2] = []
	var margin := Circles.RADIUS + 6.0
	for row in range(3):
		for column in range(6):
			slots.append(Vector2(margin + column * (area.size.x - 2 * margin) / 5.0,
				margin + row * (area.size.y - 2 * margin) / 2.0) / area.size)
	for index in range(notes.size()):
		var original: Vector2 = notes[index].position
		var chosen := Vector2.ZERO
		var best := INF
		for slot in slots:
			if index > 0 and ((slot - notes[index - 1].position) * area.size).length() > maximum_jump:
				continue
			var occupied := false
			for previous in range(index - 1, -1, -1):
				if notes[index].time - notes[previous].time > approach_seconds + Session.GOOD_WINDOW:
					break
				if slot.is_equal_approx(notes[previous].position):
					occupied = true
					break
			var distance := ((slot - original) * area.size).length_squared()
			if not occupied and distance < best:
				chosen = slot
				best = distance
		assert(best < INF, "Circle chart exceeds the number of readable targets on screen.")
		notes[index].position = chosen
	return notes
