extends Control
## Fit the authored battle canvas; excess viewport space is covered by CombatFrame.
@export var design_size := Vector2(1200, 800)
@onready var canvas: Control = get_parent()

func _ready() -> void:
	fit_viewport()
	get_viewport().size_changed.connect(fit_viewport)

# Fit without stretching the composition or exposing a second, static forest.
func fit_viewport() -> void:
	var available := get_viewport_rect().size
	var zoom := minf(available.x / design_size.x, available.y / design_size.y)
	canvas.scale = Vector2.ONE * zoom
	canvas.position = (available - design_size * zoom) * 0.5
	position = Vector2.ZERO
	size = design_size
