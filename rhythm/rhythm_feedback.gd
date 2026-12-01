extends Control
## Shared hit sparks, judgement pulses, and countdown for combat and practice.
const FONT = preload("res://ui/clear_font.tres")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Strum = preload("res://rhythm/strum_visuals.gd")
const COUNTDOWN_SECONDS := 2.0
@export var hit_lifetime := 0.30
@export var judgement_lifetime := 0.65
@export var swell_amount := 0.18
var instrument := "piano"
var practice := false
var countdown_left := 0.0
var message := ""
var message_age := 1.0
var message_color := Color.WHITE
var bursts: Array[Dictionary] = []

func reset(mode: String, in_practice: bool = false) -> void:
	instrument = mode
	practice = in_practice
	countdown_left = 0.0
	message = ""
	bursts.clear()
	queue_redraw()

func judge(text: String, successful: bool) -> void:
	message = text.capitalize()
	message_age = 0.0
	message_color = Color("f2cf86") if successful else Color("f29e91")
	queue_redraw()

# Position a short burst at the actual hit line or circle, rather than at the cursor.
func hit(note: Dictionary) -> void:
	var point := Vector2(600, 630) if practice else Vector2(180, 350)
	var color := Color("f2cf86")
	if instrument == "piano":
		var lane := 0
		while (1 << lane) != int(note.mask):
			lane += 1
		point = Vector2(367.5 + lane * 155, 630) if practice else Vector2(200 + lane * 145, 550)
		color = [Color("88dbd3"), Color("abc7ff"), Color("d3b0ec"), Color("f5cf85")][lane]
	elif instrument == "guitar":
		color = Strum.direction_color(int(note.direction))
	else:
		var area := Circles.PRACTICE_AREA if practice else Circles.COMBAT_AREA
		point = area.position + Vector2(note.position) * area.size
	bursts.append({"point": point, "color": color, "age": 0.0})
	queue_redraw()

func countdown_text() -> String:
	if countdown_left <= 0:
		return ""
	return ["3", "2", "1", "Start!"][clampi(int((COUNTDOWN_SECONDS - countdown_left) / 0.5), 0, 3)]

func _process(delta: float) -> void:
	if get_parent().get("paused") == true:
		return
	message_age += delta
	for index in range(bursts.size() - 1, -1, -1):
		bursts[index].age += delta
		if bursts[index].age >= hit_lifetime:
			bursts.remove_at(index)
	queue_redraw()

func _swell(age: float) -> float:
	return 1.0 + swell_amount * sin(clampf(age / 0.22, 0, 1) * PI)

func _label(text: String, point: Vector2, pixels: int, color: Color, swell: float) -> void:
	var zoom := minf(size.x / 1200.0, size.y / 800.0)
	var origin := (size - Vector2(1200, 800) * zoom) * 0.5
	draw_set_transform(origin + point * zoom, 0, Vector2.ONE * zoom * swell)
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	draw_string_outline(FONT, Vector2(-width / 2, pixels * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 4, Color("171b21"))
	draw_string(FONT, Vector2(-width / 2, pixels * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)

func _draw() -> void:
	var zoom := minf(size.x / 1200.0, size.y / 800.0)
	draw_set_transform((size - Vector2(1200, 800) * zoom) * 0.5, 0, Vector2.ONE * zoom)
	for burst in bursts:
		var progress: float = burst.age / hit_lifetime
		var color := Color(burst.color, 1.0 - progress)
		var radius := lerpf(9.0, 30.0, progress) + (Circles.RADIUS if instrument == "timpani" else 0.0)
		draw_arc(burst.point, radius, 0, TAU, 40, color, 2, true)
		if instrument != "timpani":
			draw_line(burst.point - Vector2(42, 0), burst.point + Vector2(42, 0), Color(color, color.a * 0.6), 5, true)
		for ray in range(4):
			var direction := Vector2.from_angle(PI / 4 + ray * PI / 2)
			draw_line(burst.point + direction * radius, burst.point + direction * (radius + 7), color, 2, true)
	if countdown_left > 0:
		var age := fposmod(COUNTDOWN_SECONDS - countdown_left, 0.5)
		_label(countdown_text(), Vector2(600, 425) if practice else Vector2(430, 365), 46, Color("f2cf86"), _swell(age))
	elif message != "" and message_age < judgement_lifetime:
		message_color.a = minf(1, (judgement_lifetime - message_age) / 0.2)
		_label(message, Vector2(600, 678) if practice else Vector2(430, 670), 25, message_color, _swell(message_age))
	draw_set_transform(Vector2.ZERO)
