extends Node2D
## Three instrumental voices converge into one expanding chord.
var origins: Array = []
var target := Vector2.ZERO
var age := 0.0
const COLORS := [Color("f5cf85"), Color("abc7ff"), Color("88dbd3")]
func _process(delta: float):
	age += delta
	if age >= 1.25: queue_free()
	queue_redraw()
func note(at: Vector2, tint: Color, size: float):
	draw_set_transform(at, -.2, Vector2.ONE * size)
	draw_circle(Vector2.ZERO, 5, tint)
	draw_line(Vector2(4, 0), Vector2(4, -20), tint, 2, true)
	draw_line(Vector2(4, -20), Vector2(12, -15), tint, 3, true)
	draw_set_transform(Vector2.ZERO)
func _draw():
	for voice in range(origins.size()):
		var tint: Color = COLORS[voice % 3]
		for index in range(6):
			var progress := clampf(age / .55 - index * .045, 0, 1)
			var at: Vector2 = Vector2(origins[voice]).lerp(target, progress)
			at.y += sin(progress * PI * 2 + voice) * 28 * sin(progress * PI)
			if progress < 1:
				note(at, Color(tint, 1 - index * .1), 1.3 - index * .1)
		var burst := clampf((age - .45) / .8, 0, 1)
		if age >= .45:
			for ring in range(3):
				var radius := 20 + burst * 170 + ring * 13 + voice * 4
				draw_arc(target, radius, 0, TAU, 96, Color(tint, (1 - burst) * .6), 3 - ring * .6, true)
			for i in range(8):
				var at := target + Vector2.from_angle(i * TAU / 8 + voice * .2) * (40 + burst * 130)
				note(at, Color(tint, 1 - burst), .8)
	# Five glowing staff lines carry the chord through the enemy.
	if age >= .45:
		var alpha := clampf((1.25 - age) / .7, 0, 1)
		for i in range(5):
			var y := target.y + (i - 2) * 14
			draw_line(Vector2(target.x - 180, y), Vector2(target.x + 180, y), Color("f5cf85", alpha * .45), 2, true)
