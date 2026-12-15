extends CanvasLayer
## Small first-use cards. Gameplay freezes; GameShell ducks and continues BGM.
signal dismissed
var enabled := true
var seen: Dictionary = {}
var active_key := ""
var cards: Array[Dictionary] = []
var card_index := 0
var owner_ref: WeakRef
var _advance_queued := false
@onready var shell: Node = get_node("/root/GameShell")
@onready var screen: Control = $Screen
@onready var demo: Control = $Screen/Card/Margin/Content/Demo

func _ready() -> void:
	screen.hide()
	preload("res://rhythm/rhythm_theme.gd").button($Screen/Card/Margin/Content/Continue)
	get_viewport().size_changed.connect(_fit)
	$Screen/Card.resized.connect(_fit)
	_fit()

func _fit() -> void:
	var available := get_viewport().get_visible_rect().size
	var ui_scale := minf(available.x / 1200.0, available.y / 800.0)
	var zoom := minf(ui_scale, minf(available.x / 600.0, available.y / maxf(420.0, $Screen/Card.size.y + 40.0)))
	$Screen/Card.scale = Vector2.ONE * zoom
	$Screen/Card.position = (available - $Screen/Card.size * zoom) * 0.5

func show_once(owner: Node, key: String, pages: Array[Dictionary]) -> bool:
	if not enabled or seen.has(key):
		return true
	while not active_key.is_empty():
		await dismissed
		if not is_instance_valid(owner) or not owner.is_inside_tree() or seen.has(key):
			return seen.has(key)
	if shell.is_open:
		await shell.game_resumed
	if not is_instance_valid(owner) or not owner.is_inside_tree() or not enabled:
		return false
	active_key = key
	owner_ref = weakref(owner)
	cards.assign(pages)
	card_index = 0
	shell.open_menu(true)
	shell.layer.hide()
	screen.show()
	_render()
	await dismissed
	return seen.has(key)

func _render() -> void:
	$Screen/Card/Margin/Content/Title.text = cards[card_index].title
	$Screen/Card/Margin/Content/Body.text = cards[card_index].body
	demo.show_example(cards[card_index], shell)
	$Screen/Card/Margin/Content/Counter.text = "%d / %d" % [card_index + 1, cards.size()]
	$Screen/Card/Margin/Content/Continue.text = "Let's play" if card_index == cards.size() - 1 else "Next"
	$Screen/Card.reset_size()
	_fit.call_deferred()

func _process(_delta: float) -> void:
	if not active_key.is_empty():
		# Wrapped text settles after the container pass; shrink away any stale height.
		$Screen/Card.reset_size()
		_fit()

func advance() -> void:
	_advance_queued = false
	if active_key.is_empty():
		return
	card_index += 1
	if card_index >= cards.size():
		_finish(true)
	else:
		_render()

func cancel_for_menu() -> void:
	if not active_key.is_empty():
		_finish(false)

func cancel_owner(owner: Node) -> void:
	if owner_ref != null and owner_ref.get_ref() == owner:
		cancel_for_menu()

func _finish(completed: bool) -> void:
	if completed:
		seen[active_key] = true
	active_key = ""
	owner_ref = null
	cards.clear()
	screen.hide()
	shell.resume_game(false)
	dismissed.emit()

func _input(event: InputEvent) -> void:
	if active_key.is_empty():
		return
	# Consume every input before it can select a move, strum, or hit a circle.
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and shell.is_pause_event(event):
		cancel_for_menu()
		shell.open_menu()
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var confirm: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if (click or confirm) and not _advance_queued:
		_advance_queued = true
		advance.call_deferred()
