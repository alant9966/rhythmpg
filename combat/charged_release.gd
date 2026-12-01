extends Node2D
## One musical attack, formed from the earned notes. Presentation owns its impact timing.
@export_range(0.1, 0.8, 0.01) var flight_seconds := 0.32
@export_range(0.1, 0.5, 0.01) var charge_seconds := 0.22
@export_range(0.05, 0.3, 0.005) var windup_seconds := 0.125
@export_range(1.0, 1.5, 0.05) var visual_scale := 1.25
var instrument := "guitar"
var color := Color.WHITE
var strength := 0.0
var perfect := false
var phase := "idle"
var age := 0.0
var origin := Vector2.ZERO
var destination := Vector2.ZERO
var progress := 0.0
@onready var animation: AnimationPlayer = $AnimationPlayer

func charge(mode: String, tint: Color, notes: int) -> void:
	instrument = mode
	color = tint
	strength = clampf(notes / 16.0, 0.0, 1.0)
	perfect = false
	phase = "charge"
	age = 0.0
	show()

func release(start: Vector2, finish: Vector2, is_perfect: bool, skill: String) -> void:
	origin = start
	destination = finish
	perfect = is_perfect
	if skill == "flame":
		color = Color("ffc38a")
	phase = "travel"
	age = 0.0
	progress = 0.0
	position = start
	# Keep the curve in the editor; speed it to the Inspector's flight duration.
	animation.play("travel", -1, 1.0 / flight_seconds)
	show()

# Called in the same frame as battle damage, sound, and the enemy reaction.
func impact() -> void:
	animation.stop()
	progress = 1.0
	position = destination
	phase = "impact"
	age = 0.0
	queue_redraw()

func clear() -> void:
	animation.stop()
	phase = "idle"
	hide()

func _process(delta: float) -> void:
	age += delta
	if phase == "travel":
		position = origin.lerp(destination, progress)
		if instrument != "timpani":
			position.y -= sin(progress * PI) * 26
	elif phase == "impact" and age >= 0.22:
		clear()
	queue_redraw()

func _draw() -> void:
	if phase == "idle":
		return
	var power := (0.75 + strength * 0.5) * (1.18 if perfect else 1.0) * visual_scale
	var alpha := clampf(age / charge_seconds, 0, 1) if phase == "charge" else 1.0
	if phase == "impact":
		alpha = 1.0 - clampf(age / 0.22, 0, 1)
		power *= 1.0 + age * 4
	var tint := Color(color, alpha)
	if instrument == "timpani":
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.36))
	draw_circle(Vector2.ZERO, (19 + sin(age * 12) * 2) * power, Color(tint, alpha * 0.12))
	draw_set_transform(Vector2.ZERO)
	if instrument == "guitar":
		# Parallel strings tighten into a crescent when the warrior swings.
		if phase == "charge":
			for line in range(4):
				draw_line(Vector2(-18, -9 + line * 6), Vector2(18, -9 + line * 6), tint, 1.5, true)
		else:
			for trail in range(4):
				draw_arc(Vector2(trail * 7, 0), (22 - trail * 3) * power, PI * 0.55, PI * 1.45, 32, Color(tint, alpha * (1 - trail * 0.2)), 4 - trail * 0.7, true)
	elif instrument == "piano":
		# An illuminated chord opens into a compact travelling musical staff.
		if phase == "charge":
			for key in range(5):
				draw_rect(Rect2(-20 + key * 8, -10, 6, 20), Color(tint, alpha * (0.6 if key % 2 else 1)))
		else:
			for line in range(5):
				draw_line(Vector2(-28 * power, (line - 2) * 5), Vector2(20 * power, (line - 2) * 5), Color(tint, alpha * 0.7), 1.5, true)
			draw_arc(Vector2.ZERO, 16 * power, 0, TAU, 40, tint, 4, true)
			draw_circle(Vector2.ZERO, 6 * power, Color(tint, alpha * 0.5))
	else:
		# Elliptical rings roll along the ground; the impact rises into a drum shockwave.
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.36))
		for ring in range(3):
			draw_arc(Vector2.ZERO, (15 + ring * 9) * power, 0, TAU, 48, Color(tint, alpha * (1 - ring * 0.22)), 2.5, true)
		draw_set_transform(Vector2.ZERO)
		if phase == "impact":
			draw_line(Vector2(0, 0), Vector2(0, -90 * power), Color(tint, alpha * 0.7), 7, true)
	if (perfect and phase != "charge") or phase == "impact":
		var rays := 12 if perfect else 8
		for ray in range(rays):
			var direction := Vector2.from_angle(ray * TAU / rays + age)
			draw_line(direction * 31 * power, direction * 39 * power, tint, 2, true)
