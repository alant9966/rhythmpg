extends SceneTree
## Production encounter stages, pause-owning tutorials, save migration, and restricted-kit balance.
const Rules = preload("res://combat/battle_state.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Save = preload("res://combat/battle_save.gd")
const Progression = preload("res://combat/progression.gd")
const Difficulty = preload("res://combat/skill_rhythm.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Balance = preload("res://tests/progression_balance_helpers.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func rules_checks() -> void:
	var state := Rules.new()
	for stage in range(1, 4):
		state.encounter_id = ["warden", "witch", "king"][stage - 1]
		state.reset()
		check(state.party.size() == stage, "Each encounter introduces exactly one hero")
		var counts: Array = [[1], [2, 1], [3, 2, 2]][stage - 1]
		for actor in range(state.party.size()):
			var skills: Array[Dictionary] = state.unlocked_actions(actor).filter(func(action): return not state.is_item(action))
			check(skills.size() == counts[actor], "Each hero gains one skill per fight, with two for Maro on joining")
			check(Difficulty.for_action(skills[0]).key == "simple", "Basic attacks retain simple charts")
			check(not state.is_action_unlocked(actor, "guard"), "Guard remains a later-area utility")
			if actor > 0:
				check(not state.is_action_unlocked(actor, ["", "flame", "thunder"][actor]), "Lyra and Maro's strongest attacks remain locked")
		var saved := Save.capture(state, [], [])
		check(Save.is_valid(saved), "Every production party size can be saved")
	for actor in range(3):
		for action in state.actions(actor):
			check(Progression.unlocked(4, actor, action.id), "Area four opens all skills and utilities")
	# Both pre-progression and previous two/three-person staged saves are migrated.
	var legacy := Save.capture(state, [], [])
	legacy.encounter_id = "warden"
	legacy.enemy = Enemy.starting_stats("warden")
	legacy.enemy.max_hp = 1200
	legacy.enemy.hp = 600
	legacy.enemy.attack = 55
	legacy.erase("progression_revision")
	legacy.progression_stage = 1
	legacy.turn = 2
	legacy.queue = [{"actor": 0, "action_id": "rend", "target": -1}, {"actor": 1, "action_id": "flame", "target": -1}]
	check(Save.is_valid(legacy), "Previous staged three-hero saves remain readable")
	Save.restore(state, legacy)
	check(state.party.size() == 1 and state.queued_actions.is_empty() and state.turn_cursor == 0, "Migration removes absent heroes and locked queued moves safely")
	check(state.enemy.max_hp == 260 and state.enemy.hp == 130 and state.enemy.attack == 24, "Migration preserves enemy HP ratio with current solo balance")
	legacy.erase("progression_stage")
	legacy.erase("queue")
	legacy.erase("spent")
	Save.restore(state, legacy)
	check(state.turn_cursor == 0 and state.round_number == int(legacy.round) + 1, "A spent legacy party cannot deadlock the smaller current party")
	var invalid := Save.capture(state, [], [])
	invalid.progression_stage = 3
	check(not Save.is_valid(invalid), "Saves cannot claim a later stage")
	var trio := Rules.new()
	trio.encounter_id = "king"
	trio.reset()
	var previous_second := Save.capture(trio, [], [])
	previous_second.erase("progression_revision")
	previous_second.encounter_id = "witch"
	previous_second.progression_stage = 2
	previous_second.enemy = Enemy.starting_stats("witch")
	previous_second.queue = [{"actor": 1, "action_id": "heal", "target": 0}, {"actor": 2, "action_id": "rally", "target": -1}]
	check(Save.is_valid(previous_second), "The previous three-person stage-two save remains readable")
	Save.restore(state, previous_second)
	check(state.party.size() == 2 and state.queued_actions.is_empty() and state.turn_cursor == 0, "Vesper migration removes Maro and Lyra's newly locked healing")
	invalid = Save.capture(state, [], [])
	invalid.erase("progression_stage")
	check(not Save.is_valid(invalid), "A current save requires its progression stage")
	invalid = Save.capture(state, [], [])
	invalid.return_context = {"scene": "res://scenes/maps/overworld_map_3.tscn", "player": "Warrior", "encounter": "static_enemy_3", "position": [272, 80]}
	check(not Save.is_valid(invalid), "A return context cannot clear another boss's map")
	for id in ["warden", "witch", "king"]:
		for accuracy in ([0.5, 0.65, 1.0] if id == "king" else [0.4, 0.65, 1.0]):
			var result := Balance.simulate(id, accuracy)
			print(id, " ", accuracy, " restricted-kit balance: ", result)
			check(result.outcome == "victory", "%s is winnable with its restricted kit at %.0f%% accuracy" % [id, accuracy * 100])

func click() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(600, 400)
	Input.parse_input_event(event)
	await process_frame
	await process_frame

func dismiss_cards(tutorials: Node) -> void:
	var key: String = tutorials.active_key
	for index in range(6):
		if tutorials.active_key != key:
			return
		await click()

func await_card(scene: Node, key: String) -> bool:
	var tutorials = root.get_node("Tutorials")
	for tick in range(300):
		if tutorials.active_key == key:
			return true
		if tutorials.active_key in ["rhythm_adagio", "rhythm_statuses"]:
			check(paused and not scene.audio.music.stream_paused, "The first music-effect lesson pauses gameplay while music continues quietly")
			await dismiss_cards(tutorials)
			continue
		if not tutorials.active_key.is_empty():
			return false
		if scene.phase == "rhythm" and scene.rhythm.active and scene.rhythm.gameplay_revealed:
			Helpers.perfect(scene.rhythm)
		await create_timer(0.04).timeout
	return false

func run() -> void:
	root.get_node("Story").enabled = false
	# No sandbox fixtures: these are the same profiles and tutorials used by the player.
	rules_checks()
	var tutorials = root.get_node("Tutorials")
	var shell = root.get_node("GameShell")
	tutorials.seen.clear()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(tutorials.active_key == "fight_1" and paused and not scene.audio.music.stream_paused, "The opening cards freeze battle while BGM continues")
	check(not scene.heroes[1].visible and not scene.heroes[2].visible and not scene.hud.get_node("Portrait1").visible and not scene.hud.get_node("Portrait2").visible, "Only Rowan is visible in fight one")
	check(scene.hud.turn_order.icons.size() == 2 and scene.hud.turn_order.icons.back() == scene.get_node("HUD/TurnOrder/Warden"), "Solo turn order includes Rowan and the boss")
	var frozen: float = scene.audio.song_time()
	await create_timer(0.12).timeout
	check(scene.audio.song_time() > frozen, "Reading cards advances the music clock without advancing gameplay")
	await dismiss_cards(tutorials)
	check(not paused and tutorials.seen.has("fight_1") and scene.battle.queued_actions.is_empty(), "Click-away cards resume without clicking through to battle commands")
	scene.menu.show_actions(scene.battle, 0, "skills")
	check(scene.menu._entries.size() == 2 and scene.menu._entries[0].label == "Downstroke", "Tutorial Skills shows one move plus Back")
	scene.choose_action(1)
	check(scene.battle.queued_actions.is_empty(), "Hidden locked moves cannot be chosen through controller indices")
	scene.choose_action(0)
	check(await await_card(scene, "instrument_guitar"), "First guitar performance pauses for its tutorial")
	frozen = scene.audio.song_time()
	await create_timer(0.12).timeout
	check(paused and scene.audio.song_time() > frozen and not scene.rhythm.song_scheduled, "Guitar teaching keeps music running before selecting a song window")
	await dismiss_cards(tutorials)
	check(scene.rhythm.song_scheduled and scene.rhythm.preparation_left > 1.8 and scene.rhythm.preparation_left <= 2.0 and scene.rhythm.session.stray_inputs == 0, "Guitar starts with a fresh countdown and no accidental note input")
	Helpers.perfect(scene.rhythm)
	check(await Helpers.finish_round(scene), "A complete solo tutorial round resolves normally")
	scene.restart()
	scene.choose_action(0)
	await create_timer(scene.focus.zoom_in_seconds + scene.focus.hud_fade_seconds + 0.15).timeout
	check(tutorials.active_key.is_empty() and scene.rhythm.song_scheduled, "Known instruments do not repeat first-use cards after restart")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(scene.make_save()))
	check(scene.valid_save(snapshot) and snapshot.tutorial_seen.has("instrument_guitar"), "Save data retains completed tutorial flags")
	tutorials.seen.clear()
	scene.restore_save(snapshot)
	check(tutorials.seen.has("fight_1") and tutorials.seen.has("instrument_guitar"), "Loading restores completed lessons after a fresh tutorial state")
	scene.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "witch"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(tutorials.active_key == "fight_2" and scene.heroes[1].visible and not scene.heroes[2].visible, "Fight two introduces Lyra and hides Maro")
	await dismiss_cards(tutorials)
	for actor in range(2):
		scene.menu.show_actions(scene.battle, actor, "skills")
		check(scene.menu._entries.size() == (3 if actor == 0 else 2), "Second fight shows only each hero's unlocked skills")
	scene.choose_action(0)
	scene.choose_action(0)
	check(await await_card(scene, "instrument_piano"), "Lyra's first piano turn teaches the basic keys")
	check(not tutorials.seen.has("piano_holds"), "Simple piano does not teach unavailable chords and holds")
	await dismiss_cards(tutorials)
	Helpers.perfect(scene.rhythm)
	check(await Helpers.finish_round(scene), "Two-person fight resolves with Lyra")
	scene.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "king"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(tutorials.active_key == "fight_3" and scene.heroes[2].visible, "Fight three introduces Maro")
	await dismiss_cards(tutorials)
	shell.rebind("circle_1", KEY_G)
	for actor in range(3):
		scene.choose_action(0)
	check(await await_card(scene, "instrument_timpani"), "Maro's first turn pauses for the circle tutorial")
	check(tutorials.cards[0].body.contains("G") and paused, "Circle tutorial uses the player's live hit-key binding")
	await dismiss_cards(tutorials)
	Helpers.perfect(scene.rhythm)
	check(await Helpers.finish_round(scene), "The three-person fight resolves with the newly introduced instrument")
	# First support use adds only the new piano concepts, after the basic lesson is known.
	tutorials.seen.erase("instrument_piano")
	scene.choose_action(0)
	scene.choose_action(2)
	scene.choose_target(0)
	scene.choose_action(0)
	check(await await_card(scene, "instrument_piano"), "A skipped piano lesson can still be learned in the third fight")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await process_frame
	check(tutorials.active_key.is_empty() and shell.is_open and shell.layer.visible and paused, "Esc opens the pause menu without chaining another tutorial over it")
	shell.resume_game(false)
	scene.rhythm.resolve_now()
	scene.restart()
	scene.choose_action(0)
	scene.choose_action(2)
	scene.choose_target(0)
	scene.choose_action(0)
	check(await await_card(scene, "instrument_piano"), "An unfinished instrument tutorial is not marked as read")
	await dismiss_cards(tutorials)
	check(await await_card(scene, "piano_holds"), "The first support piano chart explains chords and holds when they become relevant")
	await dismiss_cards(tutorials)
	scene.rhythm.resolve_now()
	scene.restart()
	check(scene.battle.party.size() == 3 and scene.battle.unlocked_actions(2).size() == 4, "Restart preserves the stage-three party and skill limits")
	scene.queue_free()
	await create_timer(0.2).timeout
	print("Progression and tutorials: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
