extends Node2D
## Bounded, deterministic aftermath. No timing/global speed changes or full-screen flashes.
var kind := "strike"
var tint := Color("ffd28a")
var power := 1.0
var age := 0.0
var lifetime := .65
func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
	else:
		queue_redraw()
func _draw() -> void:
	var u := clampf(age / lifetime, 0, 1)
	var fade := (1-u) * (1-u)
	var radius := (18 + 105 * (1-pow(1-u, 3))) * power
	var color := Color(tint, fade * .8)
	if kind in ["shield", "guard", "break"]:
		for index in range(2):
			draw_arc(Vector2.ZERO, radius * (.7 + index * .25), -.9 * PI, .9 * PI, 36, color, 3 * (1-u) + 1, true)
	elif kind == "charge":
		draw_arc(Vector2.ZERO, (1-u) * 105 + 18, 0, TAU, 48, color, 3, true)
	elif kind == "thunder":
		var bolt := PackedVector2Array([Vector2(-30,-100), Vector2(8,-65), Vector2(-12,-35), Vector2(20,0), Vector2(6,26)])
		draw_polyline(bolt, color, 4, true)
	else:
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(tint, fade * .45), 2, true)
	var count := 20 if power > 1.1 else 12
	for index in range(count):
		var angle := index * 2.399963
		var direction := Vector2.from_angle(angle)
		var point := direction * radius * (.5 + (index % 4) * .13)
		if kind == "charge": point *= (1-u)
		if kind in ["heal", "fire"]: point.y -= u * 60
		draw_line(point, point + direction * (5 + 18 * fade) * power, color, 2, true)
	if kind == "strike":
		draw_line(Vector2(-65,-35) * power, Vector2(65,35) * power, Color(tint, fade), 5 * (1-u) + 1, true)
