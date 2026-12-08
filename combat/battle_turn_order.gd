extends Control
## Displays the rules' action order using icons authored in the combat scene.

# Actor IDs follow BattleState: allies first, then the enemy.
@export var icons: Array[Control] = []
@export_range(48.0, 80.0, 1.0) var slot_spacing := 56.0
@export_range(0.1, 1.0, 0.05) var move_seconds := 0.35
@export_range(0.0, 20.0, 1.0) var swap_height := 10.0

var _last_order: Array[int] = []
var _last_speeds: Array[int] = []
var _last_round := -1
var _initialized := false
var _motion: Tween
var _party_count := -1
var _authored_icons: Array[Control] = []


func _ready() -> void:
	_authored_icons.assign(icons)
	assert(not icons.is_empty(), "Assign TurnOrder icons in actor-ID order in the Inspector.")
	for icon in icons:
		assert(is_instance_valid(icon), "Every TurnOrder icon must reference an authored Control.")


# Checking four combatants is cheap; only changed orders start an animation.
func refresh(state: BattleState, animate: bool = true) -> void:
	if _party_count != state.party.size():
		_stop_motion()
		for icon in _authored_icons:
			icon.hide()
		icons.assign(_authored_icons.slice(0, state.party.size()))
		icons.append(_authored_icons.back())
		_party_count = state.party.size()
		_initialized = false
		_last_order.clear()
		_last_speeds.clear()
	assert(icons.size() == state.party.size() + 1, "TurnOrder needs one icon per ally and enemy.")
	visible = state.outcome.is_empty()
	if not visible:
		_stop_motion()
		return

	var next_order := state.display_action_order()
	var speeds: Array[int] = []
	for actor in range(icons.size()):
		speeds.append(state.effective_speed(actor))
	var previous_speeds := _last_speeds
	_last_speeds = speeds
	if animate and _initialized and next_order == _last_order:
		_last_round = state.round_number
		return

	_stop_motion()
	var can_animate := animate and _initialized and state.round_number == _last_round
	for actor in range(icons.size()):
		var icon := icons[actor]
		var slot := next_order.find(actor)
		icon.visible = slot >= 0
		icon.z_index = 0
		if slot < 0:
			continue

		var destination := Vector2(slot * slot_spacing, 0)
		if not can_animate or actor not in _last_order:
			icon.position = destination
			continue
		if icon.position.distance_to(destination) < 0.1:
			continue

		# Lift the combatant whose speed changed; its neighbours slide aside.
		var lift := 0.0
		if previous_speeds[actor] != speeds[actor]:
			lift = -swap_height if slot < _last_order.find(actor) else swap_height
			icon.z_index = 1
		if _motion == null:
			_motion = create_tween().set_parallel(true)
		_motion.tween_method(
			_move_icon.bind(icon, icon.position, destination, lift),
			0.0, 1.0, move_seconds
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_last_order = next_order.duplicate()
	_last_round = state.round_number
	_initialized = true


# An interrupted swap starts from the icon's current position, without snapping.
func _move_icon(progress: float, icon: Control, start: Vector2, destination: Vector2, lift: float) -> void:
	icon.position = start.lerp(destination, progress)
	icon.position.y += sin(progress * PI) * lift


func _stop_motion() -> void:
	if _motion != null and _motion.is_valid():
		_motion.kill()
	_motion = null
