extends Control
## Floating damage/heal text in HUD coordinates, independent of camera shake.
const FONT = preload("res://ui/combat_feedback_font.tres")
const LIFETIME := 1.9
const RISE_SPEED := 16.0
var notices: Array[Dictionary] = []
var popups: Array[Dictionary] = []

# Keep the message, color, position, and remaining lifetime of one floating label.
func show_popup(message: String, point: Vector2, color: Color) -> void:
	# Separate nearby damage/status labels instead of drawing them on top of each other.
	for popup in popups:
		if absf(popup.position.x - point.x) < 90 and absf(popup.position.y - point.y) < 33:
			point.y = popup.position.y - 36
	popups.append({"text": message, "position": point, "life": LIFETIME, "color": color})
	queue_redraw()

func clear() -> void:
	popups.clear()
	notices.clear()
	queue_redraw()

# Move labels upward and remove expired ones, working backward so removals do not skip entries.
func _process(delta: float) -> void:
	for index in range(notices.size() - 1, -1, -1):
		notices[index].life -= delta
		if notices[index].life <= 0:
			notices.remove_at(index)
	for index in range(popups.size() - 1, -1, -1):
		popups[index].life -= delta
		popups[index].position.y -= delta * RISE_SPEED
		if popups[index].life <= 0:
			popups.remove_at(index)
	queue_redraw()

# Center each message and give it an outline so damage numbers stay readable over the scenery.
func _draw() -> void:
	_draw_notices()
	for popup in popups:
		var color: Color = popup.color
		color.a = minf(1, popup.life * 2)
		var font_size := int(28 + 4 * maxf(0, 1 - (LIFETIME - popup.life) / .14)) if str(popup.text).is_valid_int() else 18
		var width := FONT.get_string_size(popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var point: Vector2 = popup.position - Vector2(width * 0.5, 0)
		point.x = clampf(point.x, 14, maxf(14, get_viewport_rect().size.x - width - 14))
		point.y = maxf(point.y, font_size + 14)
		draw_string_outline(FONT, point + Vector2(0, 2), popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, Color(0, 0, 0, .55 * color.a))
		draw_string_outline(FONT, point, popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color("101318", color.a))
		draw_string(FONT, point, popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func show_status(hero: String, id: String, remaining: int, removed: bool = false) -> void:
	var definition: Dictionary = preload("res://combat/rhythm_statuses.gd").DEFINITIONS[id]
	# A party support action can clear and grant several effects at once.
	# Keep one legible notice per hero, prioritizing the newly active effect.
	for notice in notices:
		if notice.get("hero", "") == hero and notice.life > 2.85:
			if removed and not notice.get("removed", false): return
			notices.erase(notice)
			break
	var title: String = hero + "  /  " + ("Cleared " if removed else "") + definition.name
	var detail: String = "Effect removed" if removed else preload("res://combat/rhythm_statuses.gd").SHORT[id] + "  /  %d performance%s" % [remaining, "" if remaining == 1 else "s"]
	notices.append({"hero": hero, "removed": removed, "title": title, "detail": detail, "good": definition.good or removed, "life": 3.0})
	if notices.size() > 3: notices.pop_front()
	queue_redraw()

func _draw_notices() -> void:
	for index in range(notices.size()):
		var notice: Dictionary = notices[index]
		var tint := Color("a5e6c5") if notice.good else Color("ffb29d")
		var at := Vector2(422, 165 + index * 53)
		var alpha := minf(1, notice.life * 3)
		draw_string_outline(FONT, at, notice.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color("101318", alpha))
		draw_string(FONT, at, notice.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(tint, alpha))
		draw_string_outline(FONT, at + Vector2(0, 21), notice.detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("101318", alpha))
		draw_string(FONT, at + Vector2(0, 21), notice.detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e8e7df", alpha))
