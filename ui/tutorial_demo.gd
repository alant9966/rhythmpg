extends Control
## Silent looping illustrations. Their clock never touches battle, audio, or scoring.
const Style = preload("res://rhythm/rhythm_theme.gd")
const FONT = preload("res://ui/clear_font.tres")
const Strum = preload("res://rhythm/strum_visuals.gd")
var mode := "battle"
var age := 0.0
var mask := 3
var heroes := 1
var shell: Node
func _init():
	custom_minimum_size = Vector2(438, 178)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func show_example(page: Dictionary, owner_shell: Node):
	shell = owner_shell
	mode = page.get("demo", "battle")
	mask = int(page.get("mask", 3))
	heroes = int(page.get("heroes", 1))
	age = 0
	queue_redraw()
func _process(delta: float):
	if is_visible_in_tree():
		age += delta
		queue_redraw()
func text(value: String, at: Vector2, px: int = 14, tint: Color = Style.INK):
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
func key(value: String, at: Vector2, lit: bool = false, width: float = 48):
	draw_style_box(Style.panel(Color("4b4934") if lit else Color("23251f"), Style.GOLD if lit else Color("5c5646")), Rect2(at, Vector2(width, 29)))
	draw_string(FONT, at + Vector2(0, 20), value, HORIZONTAL_ALIGNMENT_CENTER, width, 13, Style.GOLD if lit else Style.INK)
func bar(at: Vector2, fill: float, tint: Color, width: float = 72):
	draw_rect(Rect2(at, Vector2(width, 5)), Color("3c4034"))
	draw_rect(Rect2(at, Vector2(width * clampf(fill, 0, 1), 5)), tint)
func _draw():
	if shell == null: return
	draw_style_box(Style.panel(Color("131712"), Color("484837")), Rect2(Vector2.ZERO, size))
	var zoom := minf(size.x / 438.0, size.y / 178.0)
	draw_set_transform((size - Vector2(438, 178) * zoom) * .5, 0, Vector2.ONE * zoom)
	match mode:
		"guitar": guitar()
		"piano", "holds": piano()
		"timpani": circles()
		"joint": joint()
		"effects": effects()
		_: party()
	text("LOOPING EXAMPLE", Vector2(14, 165), 10, Style.MUTED)
	draw_set_transform(Vector2.ZERO)
func guitar():
	var phase := fposmod(age, 2.5)
	var hit := phase >= 1.75 and phase < 2.15
	var direction := 1 if int(age / 2.5) % 2 == 0 else -1
	text("HOLD", Vector2(18, 24), 12, Style.GOLD)
	for y in [49, 61, 73, 85]: draw_line(Vector2(28, y), Vector2(293, y), Color("655b45"), 1)
	draw_line(Vector2(65, 37), Vector2(65, 96), Style.INK, 3)
	var at := Vector2(lerpf(282, 65, clampf(phase / 1.75, 0, 1)), 67)
	if phase < 2.15:
		draw_circle(at, 16 + (3 if hit else 0), Strum.direction_color(direction))
		Strum.arrow(self, at, direction, 26, Color("152031"))
	for i in range(3): key(shell.key_name("guitar_%d" % (i + 1)), Vector2(24 + i * 60, 115), (mask & (1 << i)) != 0)
	text("STRUM" if hit else "WAIT", Vector2(322, 61), 16, Style.GOLD if hit else Style.MUTED)
	key(shell.key_name("strum_down" if direction == 1 else "strum_up"), Vector2(314, 115), hit, 100)
func piano():
	var phase := fposmod(age, 3.4)
	var hold := mode == "holds" and int(age / 3.4) % 2 == 1
	var chord := mode == "holds" and not hold
	var down := phase >= 1.7 and phase < (2.7 if hold else 2.05)
	var y := 30 + phase / 1.7 * 72
	text("HOLD THE TAIL" if hold else ("PRESS TOGETHER" if chord else "PRESS AT THE LINE"), Vector2(18, 23), 12, Style.GOLD)
	for i in range(4):
		var x := 28 + i * 59
		draw_line(Vector2(x + 23, 32), Vector2(x + 23, 103), Color("3f4438"), 1)
		var active := i == 1 or (chord and i == 3)
		if active and phase < (2.7 if hold else 2.05):
			if hold: draw_line(Vector2(x + 23, y - 43), Vector2(x + 23, minf(y, 102)), Color("abc7ff"), 9)
			draw_rect(Rect2(x + 4, minf(y, 102) - 7, 38, 7), Color("abc7ff"))
		key(shell.key_name("piano_%d" % (i + 1)), Vector2(x, 115), active and down)
	draw_line(Vector2(24, 102), Vector2(261, 102), Style.INK, 3)
	text("KEEP HELD" if hold and down else ("PRESS" if down else "WAIT"), Vector2(296, 77), 16, Style.GOLD if down else Style.MUTED)
func circles():
	var phase := fposmod(age, 2.7)
	var hit := phase >= 1.9 and phase < 2.3
	var center := Vector2(132, 79)
	text("AIM INSIDE", Vector2(18, 24), 12, Style.GOLD)
	draw_arc(center, 27, 0, TAU, 64, Style.GOLD, 2, true)
	if phase < 2.3: draw_arc(center, lerpf(57, 27, clampf(phase / 1.9, 0, 1)), 0, TAU, 64, Color("a5e6c5"), 2, true)
	text("1", center + Vector2(-4, 6), 19)
	var cursor := center + Vector2(70, 32).lerp(Vector2(10, 9), clampf(phase / .8, 0, 1))
	draw_colored_polygon(PackedVector2Array([cursor, cursor + Vector2(0, 16), cursor + Vector2(5, 11), cursor + Vector2(12, 11)]), Style.INK)
	text("HIT" if hit else "WAIT FOR THE RING", Vector2(230, 73), 15, Style.GOLD if hit else Style.MUTED)
	key(shell.key_name("circle_1"), Vector2(232, 111), hit)
	key(shell.key_name("circle_2"), Vector2(292, 111), hit)
	text("or click", Vector2(351, 130), 12, Style.MUTED)
func joint():
	var progress := fposmod(age, 6.0) / 6.0
	text("SPEND MP TOGETHER", Vector2(18, 25), 12, Style.GOLD)
	bar(Vector2(25, 46), minf(progress * 2, 1), Style.GOLD, 387)
	text("%d / 30" % mini(30, int(progress * 60)), Vector2(182, 75), 17, Style.GOLD)
	var current := clampi(int((progress - .5) * 6), 0, 2)
	for i in range(3): key(["Guitar", "Piano", "Drums"][i], Vector2(26 + i * 134, 106), progress >= .5 and current == i, 118)
func effects():
	text("SAME HIT TIME / DIFFERENT READING TIME", Vector2(18, 24), 12, Style.GOLD)
	var phase := fposmod(age, 3.0)
	for i in range(2):
		var y := 63.0 + i * 51
		text("Adagio" if i == 0 else "Presto", Vector2(18, y + 5), 14, Color("a5e6c5") if i == 0 else Color("ffb29d"))
		draw_line(Vector2(137, y - 16), Vector2(137, y + 16), Style.INK, 2)
		var reading := 1.8 if i == 0 else 1.275
		if phase >= 2.0 - reading and phase <= 2.2:
			var x := 137 + clampf((2.0 - phase) / reading, 0, 1) * 266
			draw_circle(Vector2(x, y), 8, Color("a5e6c5") if i == 0 else Color("ffb29d"))
func party():
	var phase := fposmod(age, 3.2) / 3.2
	var count := clampi(heroes, 1, 3)
	var names := ["Rowan", "Lyra", "Maro"]
	var title: String = {"shield": "SHIELDS ABSORB DAMAGE", "heal": "RESTORE HP", "health": "AN HP POTION RESTORES HEALTH", "rally": "RESTORE MP / ACT SOONER", "guard": "GUARD / RECOVER", "thorn": "CLEAR THORN MARKS", "charge": "BIG ATTACK NEXT / PREPARE SHIELDS", "skills": "NEW SKILLS / MORE CHOICES", "battle": "CHOOSE / PLAY / ATTACK"}.get(mode, "YOUR PARTY")
	text(title, Vector2(18, 24), 12, Style.GOLD)
	for i in range(count):
		var center := Vector2(82 + i * 135, 73)
		draw_circle(center + Vector2(0, -10), 11, Style.INK)
		draw_line(center + Vector2(0, 3), center + Vector2(0, 25), Style.INK, 4, true)
		draw_line(center + Vector2(-16, 13), center + Vector2(16, 13), Style.INK, 3, true)
		var name_width := FONT.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		text(names[i], center + Vector2(-name_width * .5, 63), 14)
		var healing := mode in ["health", "heal", "thorn"]
		bar(center + Vector2(-36, 37), lerpf(.3, 1.0, phase) if healing else .8, Color("9ba982"))
		if mode in ["shield", "charge", "guard"]:
			draw_arc(center, 36 + sin(phase * PI) * 3, PI, TAU * 1.5, 48, Color("abc7ff", .5 + phase * .5), 3, true)
		if mode == "rally": bar(center + Vector2(-36, 46), phase, Color("abc7ff"))
		if mode == "thorn" and phase < .6: text("X", center + Vector2(25, -12), 20, Color("ffb29d"))
	if mode in ["battle", "skills"]:
		text(["Choose a skill", "Play the rhythm", "Land the attack"][clampi(int(phase * 3), 0, 2)], Vector2(228, 83), 17, Style.GOLD)
