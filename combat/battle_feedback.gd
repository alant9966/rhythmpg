extends Control
## Floating damage/heal text in HUD coordinates, independent of camera shake.
const FONT = preload("res://ui/clear_font.tres")
const LIFETIME := 1.3
const RISE_SPEED := 25.0
var popups: Array[Dictionary] = []

# Keep the message, color, position, and remaining lifetime of one floating label.
func show_popup(message: String, point: Vector2, color: Color) -> void:
	popups.append({"text": message, "position": point, "life": LIFETIME, "color": color})
	queue_redraw()

func clear() -> void:
	popups.clear()
	queue_redraw()

# Move labels upward and remove expired ones, working backward so removals do not skip entries.
func _process(delta: float) -> void:
	for index in range(popups.size() - 1, -1, -1):
		popups[index].life -= delta
		popups[index].position.y -= delta * RISE_SPEED
		if popups[index].life <= 0:
			popups.remove_at(index)
	queue_redraw()

# Center each message and give it an outline so damage numbers stay readable over the scenery.
func _draw() -> void:
	for popup in popups:
		var color: Color = popup.color
		color.a = minf(1, popup.life * 2)
		var font_size := 31 if str(popup.text).is_valid_int() else 16
		var width := FONT.get_string_size(popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var point: Vector2 = popup.position - Vector2(width * 0.5, 0)
		draw_string_outline(FONT, point, popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color("161710"))
		draw_string(FONT, point, popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
