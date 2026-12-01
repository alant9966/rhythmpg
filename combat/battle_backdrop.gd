extends TextureRect
## Keeps the editor-authored design canvas centered and the forest edge-to-edge.
@export var design_size := Vector2(1200, 800)
@onready var canvas: Control = get_parent()

func _ready() -> void:
	fit_viewport()
	get_viewport().size_changed.connect(fit_viewport)

# Fit the 1200 by 800 layout inside the window, then stretch the forest across any side margins.
func fit_viewport() -> void:
	var available := get_viewport_rect().size
	var zoom := minf(available.x / design_size.x, available.y / design_size.y)
	canvas.scale = Vector2.ONE * zoom
	canvas.position = (available - design_size * zoom) * 0.5
	var bounds := canvas.get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	position = bounds.position
	size = bounds.size
