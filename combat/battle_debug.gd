extends Control
## Development-only controls; release exports cannot skip encounters.
signal skip_requested
@export var enabled := true
@onready var skip_button: Button = $SkipBattle

func _ready() -> void:
	skip_button.pressed.connect(skip_requested.emit)
	set_phase("select")

func is_enabled() -> bool:
	return enabled and OS.is_debug_build()

func set_phase(phase: String) -> void:
	# Keep the test button in the planning header; F9 also works during performances.
	visible = is_enabled() and phase in ["select", "target"]

# This scene is instanced last, so F9 is handled before the rhythm input consumes keys.
func _input(event: InputEvent) -> void:
	if not is_enabled() or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		skip_requested.emit()
