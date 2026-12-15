extends Control
## Static forest strips, independent of camera pan, shake, tint, and HUD opacity.
const MATTE := Color("10110f")
@onready var canvas: Control = get_parent().get_parent()
@onready var background: Sprite2D = canvas.get_node("Battlefield/Background")
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	get_viewport().size_changed.connect(queue_redraw)
	queue_redraw()
func content_rect() -> Rect2:
	return canvas.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, canvas.size)
func strips() -> Array[Rect2]:
	var viewport := get_viewport_rect()
	var content := content_rect().intersection(viewport)
	return [Rect2(0, 0, content.position.x, viewport.size.y),
		Rect2(content.end.x, 0, viewport.end.x - content.end.x, viewport.size.y),
		Rect2(content.position.x, 0, content.size.x, content.position.y),
		Rect2(content.position.x, content.end.y, content.size.x, viewport.end.y - content.end.y)]
func _draw() -> void:
	if not is_instance_valid(canvas): return
	for strip in strips():
		if strip.has_area():
			draw_rect(strip, MATTE)
			draw_texture_rect_region(background.texture, strip, source_region(strip), Color(.45, .45, .45, 1), false, false)

func source_region(strip: Rect2) -> Rect2:
	# Use the resting composition rather than the animated battlefield transform.
	# Mirror UVs extend the forest naturally even into very wide side margins.
	var texture_size := background.texture.get_size()
	var cover := canvas.size + Vector2.ONE * 32
	var base_scale := maxf(cover.x / texture_size.x, cover.y / texture_size.y)
	var base := canvas.get_global_transform_with_canvas() * Rect2((canvas.size - texture_size * base_scale) * .5, texture_size * base_scale)
	return Rect2((strip.position - base.position) / base.size * texture_size, strip.size / base.size * texture_size)
