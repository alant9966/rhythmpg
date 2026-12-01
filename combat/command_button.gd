extends Button

## Traditional battle-menu rows, with independently aligned hotkey and MP cost.
const BODY = preload("res://ui/clear_font.tres")
var key_label := ""
var command_name := ""
var price := ""
@export var inspect_color := Color("aaa595")
@export var inspect_selected_color := Color("686150")
var inspect_only := false:
	set(value):
		inspect_only = value
		if is_node_ready():
			_apply_inspect_style()
@onready var _action_pressed_style: StyleBox = get_theme_stylebox("pressed")

func _ready() -> void:
	_apply_inspect_style()

# Inspection rows remain focusable, but never show a mouse press or a hand cursor.
# Reused action/Back rows restore their original editor-authored pressed style.
func _apply_inspect_style() -> void:
	button_mask = 0 if inspect_only else MOUSE_BUTTON_MASK_LEFT
	mouse_default_cursor_shape = Control.CURSOR_ARROW if inspect_only else Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("pressed", get_theme_stylebox("normal") if inspect_only else _action_pressed_style)
	queue_redraw()

# Set the shortcut, skill name, cost, and colors for one battle-menu row.
func configure(key: String, label: String, cost: String) -> void:
	key_label = key
	command_name = label
	price = cost
	queue_redraw()

# Draw the three columns ourselves so skill names and costs stay neatly aligned.
func _draw() -> void:
	var selected := not disabled and has_focus()
	var ink := Color("27241e") if selected else (Color("6e6b63") if disabled else Color("eee7d7"))
	if inspect_only:
		ink = inspect_selected_color if selected else inspect_color
	var secondary := Color("625844") if selected else Color("9c9482")

	if selected:
		draw_colored_polygon(PackedVector2Array([Vector2(10, 10), Vector2(10, 21), Vector2(17, 15.5)]), ink)

	draw_string(BODY, Vector2(24, 21), key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, secondary)
	draw_string(BODY, Vector2(48, 22), command_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ink)

	if not price.is_empty():
		draw_string(BODY, Vector2(size.x - 78, 21), price, HORIZONTAL_ALIGNMENT_RIGHT, 66, 14, secondary)
