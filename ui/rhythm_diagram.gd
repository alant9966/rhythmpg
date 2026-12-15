extends Control
## Small instructional drawings using the same colors and remapped keys as gameplay.
const Style = preload("res://rhythm/rhythm_theme.gd")
const FONT = preload("res://ui/clear_font.tres")
var mode := "battle"
var shell: Node
func _init():
	custom_minimum_size = Vector2(0, 146)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func text(value: String, point: Vector2, px: int = 16, tint: Color = Style.INK):
	draw_string(FONT, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
func key(value: String, at: Vector2, lit: bool = false):
	draw_style_box(Style.panel(Color("3b3d30") if lit else Color("23251f"), Style.GOLD if lit else Color("5c5646")), Rect2(at, Vector2(48, 30)))
	draw_string(FONT, at + Vector2(0, 21), value, HORIZONTAL_ALIGNMENT_CENTER, 48, 15, Style.GOLD if lit else Style.INK)
func arrow(at: Vector2, direction: Vector2, tint: Color = Style.GOLD):
	draw_line(at - direction * 13, at + direction * 13, tint, 3, true)
	var side := direction.orthogonal()
	draw_polyline(PackedVector2Array([at + direction * 5 + side * 7, at + direction * 13, at + direction * 5 - side * 7]), tint, 3, true)
func _draw():
	if shell == null: return
	draw_style_box(Style.panel(Color("141713"), Color("484837")), Rect2(Vector2.ZERO, size))
	var zoom := minf(size.x / 720.0, size.y / 146.0)
	draw_set_transform((size - Vector2(720, 146) * zoom) * .5, 0, Vector2.ONE * zoom)
	match mode:
		"effects":
			for i in range(3):
				var x := 26.0 + i * 242
				var tint := Color("ffb29d") if i == 1 else Color("a5e6c5")
				text(["ADAGIO", "PRESTO", "CLARITY"][i], Vector2(x, 35), 17, tint)
				text(["More reading time.", "Less reading time.", "Clears music debuffs."][i], Vector2(x, 69), 15)
				text(["Notes arrive more slowly.", "Watch the notes closely.", "Blocks new music debuffs."][i], Vector2(x, 96), 13, Style.MUTED)
		"battle":
			for i in range(3):
				var x := 26.0 + i * 242
				text(["01  PLAN", "02  PLAY", "03  RESOLVE"][i], Vector2(x, 35), 17, Style.GOLD)
				text(["Choose each ally's skill.", "Follow their rhythm.", "Watch the action land."][i], Vector2(x, 69), 15)
				text(["Items can heal or revive.", "Better timing = stronger skills.", "Then plan the next round."][i], Vector2(x, 96), 13, Style.MUTED)
				if i < 2: arrow(Vector2(x + 219, 64), Vector2.RIGHT)
		"piano":
			for i in range(4):
				var x := 54.0 + i * 64
				draw_line(Vector2(x + 24, 17), Vector2(x + 24, 93), Color("414537"), 1)
				key(shell.key_name("piano_%d" % (i + 1)), Vector2(x, 105), i == 1)
				draw_rect(Rect2(x + 5, 73 if i == 1 else (37 if i != 3 else 55), 38, 9), [Color("88dbd3"), Color("abc7ff"), Color("d3b0ec"), Color("f5cf85")][i])
				if i == 3: draw_line(Vector2(x + 24, 25), Vector2(x + 24, 55), Color("f5cf85"), 10)
			draw_line(Vector2(44, 82), Vector2(312, 82), Style.INK, 3)
			arrow(Vector2(344, 48), Vector2.DOWN)
			text("Press at the white line", Vector2(389, 54), 18, Style.GOLD)
			text("Same row: press together.", Vector2(389, 84), 15)
			text("Long tail: keep holding.", Vector2(389, 110), 15)
		"guitar":
			for y in [32, 44, 56, 68]: draw_line(Vector2(45, y), Vector2(325, y), Color("6e634b"), 1)
			draw_line(Vector2(85, 16), Vector2(85, 83), Style.INK, 3)
			for i in range(3):
				var at := Vector2(85 + i * 97, 50)
				draw_circle(at, 17, Color("f2c675") if i != 1 else Color("88dbd3"))
				arrow(at, Vector2.DOWN if i != 1 else Vector2.UP, Color("152031"))
				key(shell.key_name("guitar_%d" % (i + 1)), Vector2(55 + i * 64, 105), i < 2)
			arrow(Vector2(345, 51), Vector2.LEFT)
			text("Hold the lit fret keys", Vector2(389, 40), 18, Style.GOLD)
			text("Down arrow: " + shell.key_name("strum_down"), Vector2(389, 73), 15)
			text("Up arrow: " + shell.key_name("strum_up"), Vector2(389, 99), 15)
			text("Strum when the arrow reaches the line.", Vector2(389, 124), 13, Style.MUTED)
		"timpani":
			for i in range(2):
				var at := Vector2(86 + i * 174, 62)
				draw_arc(at, 25, 0, TAU, 48, Style.GOLD, 2, true)
				draw_arc(at, 43 if i == 0 else 26, 0, TAU, 48, Color("9ba982"), 2, true)
				text("1", at + Vector2(-5, 6), 19)
				text("WAIT" if i == 0 else "HIT", at + Vector2(-19, 69), 13, Style.MUTED if i == 0 else Style.GOLD)
			arrow(Vector2(172, 62), Vector2.RIGHT)
			text("Aim inside the circle", Vector2(389, 44), 18, Style.GOLD)
			text("Hit when both rings meet.", Vector2(389, 76), 15)
			text("Click, or press %s / %s." % [shell.key_name("circle_1"), shell.key_name("circle_2")], Vector2(389, 105), 15)
	draw_set_transform(Vector2.ZERO)
