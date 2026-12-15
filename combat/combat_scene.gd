extends Control
## Coordinates planning and action resolution. Child nodes own presentation and UI.
const Rules = preload("res://combat/battle_state.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const TutorialContent = preload("res://combat/tutorial_content.gd")
@export_enum("warden", "witch", "king", "executioner") var encounter_id := "warden"
@export_range(0.25, 3.0, 0.05) var victory_return_delay := 1.25
var _return_scheduled := false
const Save = preload("res://combat/battle_save.gd")
const Phase = preload("res://combat/battle_phase.gd")

const Stage = preload("res://combat/battle_stage.gd")
const Roster = preload("res://combat/battle_roster.gd")
const Effects = preload("res://combat/battle_effects.gd")
const HUD = preload("res://combat/battle_hud.gd")
const Feedback = preload("res://combat/battle_feedback.gd")
const Menu = preload("res://combat/battle_menu.gd")
const Focus = preload("res://combat/battle_focus.gd")
const Presentation = preload("res://combat/battle_presentation.gd")
const Audio = preload("res://combat/battle_audio.gd")
const PerformanceNotes = preload("res://combat/performance_notes.gd")
const Rhythm = preload("res://combat/combat_rhythm.gd")

@onready var shell: Node = get_node("/root/GameShell")
@onready var debug_controls: Control = $DebugControls
@onready var stage: Stage = $Battlefield
@onready var roster: Roster = $Battlefield/Actors
@onready var effects: Effects = $Battlefield/Effects
@onready var hud: HUD = $HUD
@onready var feedback: Feedback = $HUD/Feedback
@onready var menu: Menu = $CommandMenu
@onready var focus: Focus = $RhythmFocus
@onready var presentation: Presentation = $ActionPresentation
@onready var audio: Audio = $Audio
@onready var performance_notes: PerformanceNotes = $Battlefield/PerformanceNotes
@onready var rhythm: Rhythm = $RhythmOverlay
@onready var heroes: Array[Node2D] = roster.party
@onready var foe: Node2D = roster.enemy

var battle: BattleState = Rules.new()
var phase := Phase.SELECT:
	set(value):
		phase = value
		if is_node_ready():
			hud.phase = value
			debug_controls.set_phase(value)
var banner := "The Warden stirs. Rowan takes the lead.":
	set(value):
		banner = value
		if is_node_ready():
			hud.banner = value
# A restart changes this number. Any older action still waiting on an animation must stop.
var _run_id := 0
var selected_action: Dictionary = {}
var selected_target := -1
var _joint_index := 0
var _joint_scores: Array[float] = []
var history: Array[String] = []
var resonance: Array[float] = []
# The latest planning point is safe to restore during any presentation callback.
var save_checkpoint: Dictionary = {}

## Set encounter data before child audio starts. All fights keep this same authored scene.
func _enter_tree() -> void:
	get_node("/root/WorldMusic").suspend()
	var game_shell := get_node("/root/GameShell")
	var flow := get_node("/root/EncounterFlow")
	var incoming: String = str(game_shell.pending_save.get("payload", {}).get("encounter_id", flow.pending_encounter_id))
	flow.pending_encounter_id = ""
	if incoming in ["warden", "witch", "king", "executioner"]:
		encounter_id = incoming
	_configure_encounter(encounter_id)

func _configure_encounter(id: String) -> void:
	encounter_id = id
	battle.encounter_id = id
	battle.reset()
	var chosen := Enemy.profile_for_id(id)
	get_node("Battlefield/Actors/Warden/Sprite").texture = chosen.texture
	var executioner_art := id == "executioner"
	get_node("Battlefield/Actors/Warden").executioner_sheet = executioner_art
	get_node("Battlefield/Actors/Warden").executioner_speed = .65 if executioner_art else 1.0
	get_node("Battlefield/Actors/Warden/AnimationPlayer").speed_scale = 1.0
	get_node("Battlefield/Actors/Warden").scale = Vector2.ONE * (2.7 if executioner_art else 3.6)
	var enemy_sprite: Sprite2D = get_node("Battlefield/Actors/Warden/Sprite")
	enemy_sprite.hframes = 12 if executioner_art else 9
	enemy_sprite.vframes = 6
	enemy_sprite.flip_h = not executioner_art
	enemy_sprite.position.y = -48 if executioner_art else -32
	var portrait: TextureRect = get_node("HUD/TurnOrder/Warden/Mask/Portrait")
	portrait.texture = portrait.texture.duplicate()
	portrait.texture.atlas = chosen.texture
	portrait.texture.region = Rect2(0, 0, 96, 96) if executioner_art else Rect2(0, 0, 64, 64)
	var battle_audio := get_node("Audio")
	if battle_audio.is_node_ready():
		battle_audio.configure_song(chosen.song)
	else:
		battle_audio.song = chosen.song
		battle_audio.get_node("BattleMusic").stream = chosen.song.stream
	banner = chosen.opening_banner

# Connect the child nodes so menu choices, rhythm results, and captions reach the right place.
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hud.configure(battle, heroes, resonance)
	roster.update_poses(battle)
	hud.phase = phase
	hud.banner = banner
	menu.action_chosen.connect(choose_action)
	menu.target_chosen.connect(choose_target)
	menu.back_requested.connect(_go_back)
	menu.restart_requested.connect(restart)
	debug_controls.skip_requested.connect(skip_battle)
	menu.practice_requested.connect(_open_lab)
	menu.pause_requested.connect(shell.open_menu)
	menu.description_changed.connect(hud.set_description)
	menu.page_changed.connect(hud.set_menu_page)
	menu.detail_changed.connect(hud.show_detail)
	presentation.caption_changed.connect(func(message: String): banner = message)
	rhythm.completed.connect(_performance_finished)
	rhythm.note_hit.connect(performance_notes.add_note)
	rhythm.before_reveal = _teach_instrument
	_show_commands()
	shell.register_scene(self)
	_show_intro.call_deferred()

func _show_intro() -> void:
	if not is_inside_tree() or not battle.outcome.is_empty():
		return
	var stage_number := battle.progression_stage()
	if stage_number <= 4:
		await get_node("/root/Tutorials").show_once(self, "fight_%d" % stage_number, TutorialContent.encounter(stage_number))

func _teach_instrument(mode: String) -> void:
	var tutorials := get_node("/root/Tutorials")
	if not str(rhythm.effect_profile.get("label", "")).is_empty():
		var lesson := "rhythm_adagio" if battle.progression_stage() == 2 else "rhythm_statuses"
		if not await tutorials.show_once(self, lesson, TutorialContent.music_statuses(battle.progression_stage())):
			return
	var completed: bool = await tutorials.show_once(self, "instrument_" + mode, TutorialContent.instrument(mode, shell, rhythm.chord_mask))
	if not completed:
		return
	if mode == "piano" and rhythm.profile != null and rhythm.profile.key != "simple":
		await tutorials.show_once(self, "piano_holds", TutorialContent.piano_holds())

func _exit_tree() -> void:
	get_node("/root/Tutorials").cancel_owner(self)

# Open the menu for the next ally who still needs to choose an action.
func _show_commands() -> void:
	if not battle.outcome.is_empty():
		_show_outcome()
		return
	phase = Phase.SELECT
	var planner := battle.next_planner()
	if planner >= 0:
		battle.turn_cursor = planner
	save_checkpoint = _snapshot()
	menu.show_actions(battle, battle.turn_cursor)

# Check the chosen skill, then ask for an ally target only when the skill needs one.
func choose_action(index: int) -> void:
	if phase != Phase.SELECT:
		return
	var actions := battle.actions(battle.turn_cursor)
	if index < 0 or index >= actions.size():
		return
	var action: Dictionary = actions[index]
	if not battle.can_plan(battle.turn_cursor, action):
		return
	selected_action = action
	selected_target = -1
	if action.target == "ally":
		phase = Phase.TARGET
		menu.show_targets(battle, action)
	else:
		_queue_selection()

func choose_target(index: int) -> void:
	if phase != Phase.TARGET or index < 0 or index >= battle.party.size():
		return
	if selected_action.id != "tonic" and battle.party[index].hp <= 0:
		return
	selected_target = index
	_queue_selection()

# Nested Back exits one page; main-menu Back releases the previous ally's plan.
func _go_back() -> void:
	if phase not in [Phase.SELECT, Phase.TARGET]:
		return
	if menu.back():
		phase = Phase.SELECT
	elif battle.undo_previous_plan():
		selected_action.clear()
		selected_target = -1
		_show_commands()

# Record this choice without using the skill yet. Everyone plans before anyone acts.
func _queue_selection() -> void:
	menu.clear()
	var actor := battle.turn_cursor
	if not battle.queue_action(actor, selected_action, selected_target):
		_show_commands()
		return
	banner = "%s selected %s" % [battle.party[actor].name, selected_action.name]
	roster.update_poses(battle)
	if battle.next_planner() >= 0:
		_show_commands()
	elif battle.begin_resolution():
		phase = Phase.RESOLVE
		_resolve_next_queued_action()

# Ask the rules who acts next. Start their rhythm game now, just before their action.
func _resolve_next_queued_action() -> void:
	feedback.clear()
	if not battle.outcome.is_empty():
		_show_outcome()
		return
	var entry := battle.take_next_action()
	if not battle.outcome.is_empty():
		_show_outcome()
		return
	if entry.is_empty():
		battle.finish_round()
		banner = "Round %d — plan your party's actions" % battle.round_number
		_show_commands()
		return
	if entry.actor == battle.party.size():
		_enemy_turn()
		return
	selected_action = battle.action_for(int(entry.actor), str(entry.action_id))
	selected_target = int(entry.target)
	# Death or resource changes can invalidate a command between planning and use.
	var target_fallen: bool = selected_action.target == "ally" and selected_action.id != "tonic" and battle.party[selected_target].hp <= 0
	if not battle.can_use(entry.actor, selected_action) or target_fallen:
		history.append("%s could not use %s." % [battle.party[entry.actor].name, selected_action.name])
		_resolve_next_queued_action()
	elif battle.is_item(selected_action):
		_resolve_player(0.0)
	else:
		_joint_index = 0
		_joint_scores.clear()
		_start_performance()

# Focus the camera on this ally and start the matching instrument challenge.
func _start_performance(quick: bool = false) -> void:
	var actor := _joint_index if selected_action.id == "joint" else battle.turn_cursor
	rhythm.effect_profile = Rules.RhythmStatuses.profile(battle.party[actor])
	phase = Phase.RHYTHM
	if quick:
		focus.switch_actor(heroes[actor])
	else:
		focus.begin(heroes[actor])
	heroes[actor].prepare_for_performance()
	audio.set_performing(true)
	banner = "%s — %s" % [battle.party[actor].name, selected_action.name]
	if selected_action.id == "joint":
		rhythm.start(battle.party[actor].instrument, "Joint Finale %d / 3" % (_joint_index + 1), 6, "", "advanced", true, .35 if quick else 2.0)
	else:
		rhythm.start_action(battle.party[actor].instrument, selected_action)
	performance_notes.begin(heroes[actor], battle.party[actor].instrument)

# Keep the rhythm score, return to the full battle view, then apply the skill.
func _performance_finished(result: Dictionary) -> void:
	if phase != Phase.RHYTHM:
		return
	# Remember which battle this wait belongs to, so restarting cannot resume an old turn.
	var token := _run_id
	var effect_actor := _joint_index if selected_action.id == "joint" else battle.turn_cursor
	Rules.RhythmStatuses.consume(battle.party[effect_actor])
	var accuracy := float(result.accuracy)
	if accuracy > 0:
		performance_notes.hold_charge()
	else:
		performance_notes.finish()
	resonance.append(accuracy)
	if selected_action.id == "joint" and _joint_index < 2:
		_joint_scores.append(accuracy)
		_joint_index += 1
		phase = Phase.FOCUS_RETURN
		_continue_joint.call_deferred(token)
		return
	phase = Phase.FOCUS_RETURN
	await focus.return_to_battle()
	if token != _run_id or phase != Phase.FOCUS_RETURN:
		return
	focus.reset()
	if selected_action.id == "joint":
		_joint_scores.append(accuracy)
		_joint_index += 1
		if _joint_index < 3:
			_start_performance()
			return
		accuracy = (_joint_scores[0] + _joint_scores[1] + _joint_scores[2]) / 3.0
	audio.set_performing(false)
	_resolve_player(accuracy)

func _continue_joint(token: int) -> void:
	if token == _run_id and phase == Phase.FOCUS_RETURN:
		_start_performance(true)

# Wind up the charged action, apply it once at impact, then show the result.
func _resolve_player(accuracy: float) -> void:
	# Remember which battle this wait belongs to, so restarting cannot resume an old turn.
	var token := _run_id
	var actor := battle.turn_cursor
	phase = Phase.RESOLVE
	banner = str(selected_action.name)
	var is_item := battle.is_item(selected_action)
	if not is_item:
		if not await presentation.windup_player(actor, selected_action, accuracy) or token != _run_id:
			return
	# Damage, healing, MP costs, and statuses happen together at the visible impact.
	var event := battle.apply_player(actor, selected_action, selected_target, accuracy)
	if event.is_empty():
		performance_notes.clear()
		_resolve_next_queued_action()
		return
	history.append(battle.last_event)
	await presentation.play_player(actor, selected_action, selected_target, event, battle, not is_item)
	if token != _run_id:
		return
	roster.update_poses(battle)
	_next_turn()

# Show the enemy warning, apply its action, and wait for its animation to finish.
func _enemy_turn() -> void:
	phase = Phase.ENEMY
	menu.clear()
	# Remember which battle this wait belongs to, so restarting cannot resume an old turn.
	var token := _run_id
	var announced := battle.intent()
	banner = str(announced.name)
	await presentation.enemy_windup()
	if token != _run_id:
		return
	var event := battle.apply_enemy()
	history.append(battle.last_event)
	await presentation.play_enemy(event, announced, battle.outcome == Phase.VICTORY)
	if token != _run_id:
		return
	roster.update_poses(battle)
	_next_turn()

func _next_turn() -> void:
	if not battle.outcome.is_empty():
		_show_outcome()
	else:
		_resolve_next_queued_action()

func _show_outcome() -> void:
	focus.reset()
	performance_notes.clear()
	phase = battle.outcome
	save_checkpoint = _snapshot()
	rhythm.cancel()
	roster.update_poses(battle)
	if phase == Phase.VICTORY:
		roster.celebrate(battle)
	banner = "The path is clear." if phase == Phase.VICTORY else "The melody fades. Try a different arrangement."
	# Victory flows straight back to exploration; only defeat needs retry controls.
	if phase == Phase.DEFEAT:
		menu.show_defeat()
	else:
		menu.clear()
	if phase == Phase.VICTORY and not _return_scheduled:
		_return_scheduled = true
		_return_after_victory(_run_id)

# Leave a moment for the victory pose. Pausing freezes this wait; restarting cancels it.
func _return_after_victory(token: int) -> void:
	await get_tree().create_timer(victory_return_delay, false).timeout
	if token == _run_id and phase == Phase.VICTORY:
		get_node("/root/EncounterFlow").return_after_victory()

# A test skip uses the same victory/map-return path and invalidates all pending actions.
func skip_battle() -> void:
	if not debug_controls.is_enabled() or get_tree().paused or phase in [Phase.VICTORY, Phase.DEFEAT]:
		return
	_run_id += 1
	focus.reset()
	presentation.cancel()
	stage.cancel_shake()
	rhythm.cancel()
	rhythm.effect_profile = {}
	effects.clear()
	feedback.clear()
	roster.reset_positions()
	audio.set_performing(false)
	battle.enemy.hp = 0
	battle._check_outcome()
	battle.last_event = "Battle skipped for testing."
	history.append(battle.last_event)
	_show_outcome()

# Cancel the old battle before resetting its rules, visuals, audio, and menus.
func restart() -> void:
	_run_id += 1
	_return_scheduled = false
	_joint_index = 0
	_joint_scores.clear()
	focus.reset()
	presentation.cancel()
	performance_notes.clear()
	stage.cancel_shake()
	rhythm.cancel()
	rhythm.effect_profile = {}
	effects.clear()
	feedback.clear()
	battle.reset()
	selected_action.clear()
	selected_target = -1
	history.clear()
	resonance.clear()
	roster.reset_positions()
	audio.set_performing(false)
	hud.snap_health()
	banner = Enemy.profile(battle.enemy).opening_banner
	roster.update_poses(battle)
	_show_commands()

func _open_lab() -> void:
	shell.enter_rhythm_lab()

# Handle combat shortcuts that the menus and rhythm game have not already used.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or shell.is_pause_event(event):
		return
	if phase == Phase.VICTORY:
		return # Replay/practice shortcuts must not interrupt the automatic map return.
	if shell.matches(event, "switch_mode") and phase != Phase.RHYTHM:
		_open_lab()
	elif phase in [Phase.SELECT, Phase.TARGET]:
		menu.handle_shortcut(event)
	elif phase == Phase.DEFEAT and shell.matches(event, "replay"):
		restart()

# These methods are the public scene contract consumed by GameShell.
func refresh_bindings() -> void:
	if phase == Phase.SELECT:
		menu.refresh_bindings()
	elif phase == Phase.TARGET:
		menu.show_targets(battle, selected_action)
	elif phase == Phase.DEFEAT:
		menu.show_defeat()
	elif phase == Phase.VICTORY:
		menu.clear()
	rhythm.queue_redraw()
	hud.queue_redraw()

# Read the keys again: the player may have released a fret while the pause menu was open.
func sync_after_pause(_duration_usec: int) -> void:
	rhythm.held = shell.held_mask(rhythm.instrument)

func _snapshot() -> Dictionary:
	var result := Save.capture(battle, history, resonance)
	result["return_context"] = get_node("/root/EncounterFlow").capture_origin()
	return result

# Return a separate copy of the last planning point, even if an animation is currently playing.
func make_save() -> Dictionary:
	var result := save_checkpoint.duplicate(true)
	result["story_seen"] = get_node("/root/Story").seen.duplicate()
	result["tutorial_seen"] = get_node("/root/Tutorials").seen.duplicate()
	return result

static func valid_save(data: Dictionary) -> bool:
	return Save.is_valid(data)

# Validate the save first, then rebuild the encounter from a clean starting state.
func restore_save(data: Dictionary) -> void:
	if not Save.is_valid(data):
		return
	for key in data.get("story_seen", {}):
		get_node("/root/Story").seen[key] = true
	for key in data.get("tutorial_seen", {}):
		get_node("/root/Tutorials").seen[key] = true
	var saved_id := str(data.get("encounter_id", "warden"))
	if saved_id != encounter_id:
		_configure_encounter(saved_id)
	restart()
	Save.restore(battle, data)
	# Legacy saves have no origin; never reuse the other boss's current map context.
	get_node("/root/EncounterFlow").restore_origin(data.get("return_context", {}))
	history.assign(data.history)
	resonance.assign(data.resonance)
	hud.snap_health()
	battle.last_event = "Save loaded. Choose your next action."
	roster.update_poses(battle)
	_show_commands()
