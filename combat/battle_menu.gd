extends Control
## Navigates authored menu controls. Choices are sent to the controller, never applied here.
signal action_chosen(index: int)
signal target_chosen(index: int)
signal back_requested
signal restart_requested
signal practice_requested
signal pause_requested
signal description_changed(message: String)
signal page_changed(page: String, heading: String)
signal detail_changed(entry: Dictionary)

const Content = preload("res://combat/battle_menu_content.gd")
@onready var shell: Node = get_node("/root/GameShell")
@onready var rows: Array[Node] = $Rows.get_children()
@onready var targets: Array[Node] = $Targets.get_children()
@onready var utilities: Array[Node] = $Utilities.get_children()
@onready var outcomes: Array[Node] = $Outcome.get_children()
var buttons: Array[Button] = []
var page := "hidden"
var _state: BattleState
var _actor := 0
var _entries: Array[Dictionary] = []
var _target_origin := "skills"
var _focus_generation := 0

func _ready() -> void:
	# Controls and styles live in the scene; only their contents change between pages.
	for index in range(rows.size()):
		rows[index].pressed.connect(_activate.bind(index))
		rows[index].focus_entered.connect(_highlight.bind(index))
		rows[index].mouse_entered.connect(_hover.bind(index))
	for index in range(targets.size()):
		targets[index].pressed.connect(_activate.bind(index))
	$TargetBack.pressed.connect(back_requested.emit)
	$Utilities/Practice.pressed.connect(practice_requested.emit)
	$Utilities/Restart.pressed.connect(restart_requested.emit)
	$Utilities/Pause.pressed.connect(pause_requested.emit)
	$Outcome/Replay.pressed.connect(restart_requested.emit)
	$Outcome/Practice.pressed.connect(practice_requested.emit)
	clear()

func show_actions(state: BattleState, actor: int, section: String = "main") -> void:
	_state = state
	_actor = actor
	page = section
	var entries: Array[Dictionary] = []
	match section:
		"main", "stats":
			for label in ["Skills", "Stats", "Items", "Equipment", "Back"]:
				if label == "Equipment" and actor == 0 and state.encounter_id == "executioner":
					entries.append({"label": "Joint Finale", "kind": "action", "index": 6, "tag": "%d / %d" % [state.joint_charge, state.JOINT_COST], "enabled": state.can_plan(actor, state.action_for(actor, "joint")), "detail": Content.skill(state, actor, state.action_for(actor, "joint"))})
					continue
				entries.append({"label": label, "kind": label.to_lower(), "enabled": label != "Back" or not state.queued_actions.is_empty()})
		"skills", "items":
			var actions := state.actions(actor)
			for index in range(actions.size()):
				var action: Dictionary = actions[index]
				if action.id == "joint" or not state.is_action_unlocked(actor, action.id):
					continue
				if state.is_item(action) != (section == "items"):
					continue
				entries.append({"label": action.name, "kind": "action", "index": index,
					"tag": "x%d" % state.available_item(action.id) if section == "items" else ("%d MP" % action.cost if action.cost > 0 else ""),
					"enabled": state.can_plan(actor, action),
					"detail": Content.item(state, action) if section == "items" else Content.skill(state, actor, action)})
		"equipment":
			for piece in Content.equipment(actor):
				entries.append({"label": piece.title, "kind": "inspect", "detail": Content.equipment_details(piece)})
	if section not in ["main", "stats"]:
		entries.append({"label": "Back", "kind": "back", "detail": {"title": "Back", "description": "Return to the character menu.", "summary": ""}})
	_render(entries, 1 if section == "stats" else 0)

# Ally targeting deliberately restores the existing party cards.
func show_targets(state: BattleState, action: Dictionary) -> void:
	_state = state
	_actor = state.turn_cursor
	_target_origin = "items" if state.is_item(action) else "skills"
	page = "target"
	var entries: Array[Dictionary] = []
	for index in range(state.party.size()):
		var hero: Dictionary = state.party[index]
		entries.append({"label": "%s  %s  %d/%d HP" % [shell.key_name("command_%d" % (index + 1)), hero.name, hero.hp, hero.max_hp],
			"kind": "target", "index": index, "enabled": action.id == "tonic" or hero.hp > 0})
	_render(entries)
	description_changed.emit(str(action.description))

# Only defeat offers retry/practice controls; victory has no modal menu.
func show_defeat() -> void:
	clear()
	page = "outcome"
	$Outcome.show()
	buttons.assign(outcomes)
	$Outcome/Replay.text = "Play again / " + shell.key_name("replay")
	$Outcome/Practice.text = "Rhythm Lab / " + shell.key_name("switch_mode")
	_configure_focus()

# Returning from a nested page never changes a planned action.
# Only Back from the main page asks the controller to undo the previous ally's choice.
func back() -> bool:
	if page == "target":
		show_actions(_state, _actor, _target_origin)
		return true
	if page in ["skills", "stats", "items", "equipment"]:
		show_actions(_state, _actor)
		return true
	return false

func refresh_bindings() -> void:
	if page in ["main", "stats", "skills", "items", "equipment"]:
		show_actions(_state, _actor, page)

func handle_shortcut(event: InputEvent) -> void:
	if shell.matches(event, "back"):
		back_requested.emit()
		return
	for index in range(mini(5, _entries.size())):
		if shell.matches(event, "command_%d" % (index + 1)):
			_activate(index)
			return

func clear() -> void:
	_focus_generation += 1
	for group in [$Rows, $Targets, $Utilities, $Outcome, $TargetBack]:
		group.hide()
	for button in buttons:
		button.release_focus()
	buttons.clear()
	_entries.clear()
	page = "hidden"
	page_changed.emit("hidden", "")
	detail_changed.emit({})

func _render(entries: Array[Dictionary], focus_index: int = 0) -> void:
	var next_page := page
	clear()
	page = next_page
	_entries = entries
	var heading: String = str(_state.party[_actor].name) if page in ["main", "stats"] else ("Choose an ally" if page == "target" else page.capitalize())
	page_changed.emit(page, heading)
	$Utilities.show()
	$Utilities/Practice.text = "Practice  " + shell.key_name("switch_mode")
	$Utilities/Pause.text = "Menu  Esc"
	var controls: Array[Node] = targets if page == "target" else rows
	$Targets.visible = page == "target"
	$TargetBack.visible = page == "target"
	$TargetBack.text = "Back / " + shell.key_name("back")
	$Rows.visible = page != "target"
	for index in range(controls.size()):
		var button: Button = controls[index]
		button.visible = index < entries.size()
		if not button.visible:
			continue
		var entry: Dictionary = entries[index]
		button.disabled = not entry.get("enabled", true)
		if page == "target":
			button.text = entry.label
		else:
			button.inspect_only = entry.kind == "inspect"
			button.configure(shell.key_name("command_%d" % (index + 1)), entry.label, entry.get("tag", ""))
		buttons.append(button)
	if page == "target":
		buttons.append($TargetBack)
	_configure_focus(focus_index)
	buttons.append_array(utilities)
	_highlight(focus_index)

func _activate(index: int) -> void:
	if index < 0 or index >= _entries.size() or not _entries[index].get("enabled", true):
		return
	var entry: Dictionary = _entries[index]
	match entry.kind:
		"action": action_chosen.emit(int(entry.index))
		"target": target_chosen.emit(int(entry.index))
		"back": back_requested.emit()
		"inspect": rows[index].grab_focus()
		_: show_actions(_state, _actor, entry.kind)

func _hover(index: int) -> void:
	if index < _entries.size():
		if not rows[index].disabled:
			rows[index].grab_focus()
		_highlight(index)

func _highlight(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	if page == "stats":
		detail_changed.emit(Content.stats(_state, _actor))
	else:
		detail_changed.emit(_entries[index].get("detail", {}))
	var hint := "Use arrows or hover to inspect; Enter or click to select."
	if page == "main":
		hint = "Choose %s's action." % _state.party[_actor].name
	elif page == "equipment":
		hint = "Hover or use arrows to inspect equipment. Back returns to the character menu."
	description_changed.emit(hint)

# Reused buttons need a generation check: an older deferred request must not select a newer page.
func _configure_focus(preferred: int = 0) -> void:
	var enabled: Array[Button] = []
	for button in buttons:
		if not button.disabled:
			enabled.append(button)
	for index in range(enabled.size()):
		var previous := enabled[posmod(index - 1, enabled.size())].get_path()
		var following := enabled[(index + 1) % enabled.size()].get_path()
		enabled[index].focus_neighbor_top = previous
		enabled[index].focus_neighbor_left = previous
		enabled[index].focus_previous = previous
		enabled[index].focus_neighbor_bottom = following
		enabled[index].focus_neighbor_right = following
		enabled[index].focus_next = following
	if not enabled.is_empty():
		var desired: Button = buttons[mini(preferred, buttons.size() - 1)]
		_focus_when_ready.call_deferred(desired if not desired.disabled else enabled[0], _focus_generation)

func _focus_when_ready(button: Button, generation: int) -> void:
	if generation == _focus_generation and is_inside_tree() and button.is_visible_in_tree() and not button.disabled:
		button.grab_focus()
