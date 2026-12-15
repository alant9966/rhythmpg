extends Control
## The square frame, image, and counter are all authored in status_icon.tscn.
@onready var frame: Panel = $Frame
@onready var image: TextureRect = $Image
@onready var code_label: Label = $Code
var music_code := ""
var badge_color := Color.WHITE
var pulse := 0.0
@onready var counter: Label = $Counter

func show_entry(entry: Dictionary) -> void:
	var codes: Dictionary = preload("res://combat/rhythm_statuses.gd").CODES
	music_code = codes.get(entry.id, "")
	badge_color = entry.color
	pulse = 1.0
	frame.self_modulate = entry.color
	image.visible = music_code.is_empty()
	code_label.text = music_code
	code_label.modulate = badge_color
	counter.add_theme_font_size_override("font_size", 13)
	queue_redraw()
	image.texture = entry.texture
	counter.text = entry.amount
	tooltip_text = entry.tooltip

func _process(delta: float) -> void:
	if pulse > 0:
		pulse = maxf(0, pulse - delta * 2)
		frame.self_modulate = badge_color.lerp(Color.WHITE, pulse * .6)
