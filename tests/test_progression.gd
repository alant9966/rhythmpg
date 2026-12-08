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
	check(state.party.size() == 2 and state.party[1].name == "Lyra", "Fight one has only Rowan and Lyra")
	for actor in range(2):
		var skills: Array[Dictionary] = state.unlocked_actions(actor).filter(func(action): return not state.is_item(action))
		check(skills.size() == 1 and skills[0].id == "attack" and Difficulty.for_action(skills[0]).key == "simple", "Each first-fight hero has one simple attack")
		state.turn_cursor = actor
		check(not state.can_use(actor, state.actions(actor)[1]) and not state.can_use(actor, state.actions(actor)[3]), "Locked skills and Guard cannot execute directly")
	state.encounter_id = "witch"
	state.reset()
	check(state.party.size() == 3 and state.party[2].name == "Maro", "Maro joins for fight two")
	for actor in range(3):
		var skills: Array[Dictionary] = state.unlocked_actions(actor).filter(func(action): return not state.is_item(action))
		check(skills.size() == 2 and skills[0].id == "attack" and skills[1].id == Progression.SUPPORT[actor], "Fight two unlocks exactly attack plus support")
		check(Difficulty.for_action(skills[1]).key == "standard", "Early support uses standard rather than advanced maps")
		state.turn_cursor = actor
		check(not state.can_use(actor, state.actions(actor)[1]), "The strongest attack remains locked")
		for action in state.actions(actor):
			check(Progression.unlocked(3, actor, action.id), "The later-area stage supports every skill and utility")
	# Legacy three-person Warden saves migrate to two heroes and discard now-locked choices.
	var legacy := Save.capture(state, [], [])
	legacy.encounter_id = "warden"
	legacy.enemy = Enemy.starting_stats("warden")
	legacy.enemy.max_hp = 1200
	legacy.enemy.hp = 600
	legacy.enemy.attack = 55
	legacy.erase("progression_stage")
	legacy.turn = 2
	legacy.queue = [{"actor": 0, "action_id": "rend", "target": -1}, {"actor": 1, "action_id": "flame", "target": -1}]
	check(Save.is_valid(legacy), "Pre-progression three-hero saves remain readable")
	Save.restore(state, legacy)
	check(state.party.size() == 2 and state.queued_actions.is_empty() and state.turn_cursor == 0, "Migration removes Maro and locked queued moves safely")
	check(state.enemy.max_hp == 360 and state.enemy.hp == 180 and state.enemy.attack == 28 and state.enemy.dexterity == 11, "Migration adopts easier balance while preserving enemy HP ratio")
	legacy.erase("queue")
	legacy.erase("spent")
	Save.restore(state, legacy)
	check(state.turn_cursor == 0 and state.round_number == int(legacy.round) + 1, "A legacy round with both remaining heroes already spent cannot deadlock planning")
	var invalid := Save.capture(state, [], [])
	invalid.progression_stage = 3
	check(not Save.is_valid(invalid), "Saves cannot unlock a later stage in the tutorial encounter")
	for id in ["warden", "witch"]:
		for accuracy in [0.4, 0.65, 1.0]:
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
		if not tutorials.active_key.is_empty():
			return false
		if scene.phase == "rhythm" and scene.rhythm.active and scene.rhythm.gameplay_revealed:
			Helpers.perfect(scene.rhythm)
		await create_timer(0.04).timeout
	return false

func run() -> void:
	# No sandbox fixtures: these are the same profiles and tutorials used by the player.
	rules_checks()
	var tutorials = root.get_node("Tutorials")
	var shell = root.get_node("GameShell")
	tutorials.seen.clear()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(tutorials.active_key == "fight_1" and paused and scene.audio.music.stream_paused, "The opening cards freeze the battle and BGM")
	check(not scene.heroes[2].visible and not scene.hud.get_node("Portrait2").visible and not scene.hud.party_statuses[2].visible, "Maro's actor, portrait, and statuses are absent in fight one")
	check(scene.hud.turn_order.icons.size() == 3 and scene.hud.turn_order.icons.back() == scene.get_node("HUD/TurnOrder/Warden"), "The two-hero turn order uses the boss icon, not Maro's")
	var frozen: float = scene.audio.song_time()
	await create_timer(0.12).timeout
	check(scene.audio.song_time() == frozen, "Reading cards never advances the music clock")
	await dismiss_cards(tutorials)
	check(not paused and tutorials.seen.has("fight_1") and scene.battle.queued_actions.is_empty(), "Click-away cards resume without clicking through to battle commands")
	scene.menu.show_actions(scene.battle, 0, "skills")
	check(scene.menu._entries.size() == 2 and scene.menu._entries[0].label == "Downstroke", "Tutorial Skills shows one move plus Back")
	scene.choose_action(1)
	check(scene.battle.queued_actions.is_empty(), "Hidden locked moves cannot be chosen through controller indices")
	scene.choose_action(0)
	scene.choose_action(0)
	check(await await_card(scene, "instrument_guitar"), "First guitar performance pauses for its tutorial")
	frozen = scene.audio.song_time()
	await create_timer(0.12).timeout
	check(paused and scene.audio.song_time() == frozen and not scene.rhythm.song_scheduled, "Guitar teaching pauses before selecting a song window")
	await dismiss_cards(tutorials)
	check(scene.rhythm.song_scheduled and scene.rhythm.preparation_left > 1.8 and scene.rhythm.preparation_left <= 2.0 and scene.rhythm.session.stray_inputs == 0, "Guitar starts with a fresh countdown and no accidental note input")
	Helpers.perfect(scene.rhythm)
	check(await await_card(scene, "instrument_piano"), "First piano performance pauses for its own tutorial")
	check(not tutorials.seen.has("piano_holds"), "The simple first-fight tutorial does not teach unavailable long notes")
	await dismiss_cards(tutorials)
	Helpers.perfect(scene.rhythm)
	check(await Helpers.finish_round(scene), "A complete two-hero tutorial round resolves normally")
	scene.restart()
	scene.choose_action(0)
	scene.choose_action(0)
	await create_timer(scene.focus.zoom_in_seconds + scene.focus.hud_fade_seconds + 0.15).timeout
	check(tutorials.active_key.is_empty() and scene.rhythm.song_scheduled, "Known instruments do not repeat first-use cards after restart")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(scene.make_save()))
	check(scene.valid_save(snapshot) and snapshot.tutorial_seen.has("instrument_piano"), "Save data retains completed tutorial flags")
	tutorials.seen.clear()
	scene.restore_save(snapshot)
	check(tutorials.seen.has("fight_1") and tutorials.seen.has("instrument_guitar") and tutorials.seen.has("instrument_piano"), "Loading restores completed lessons after a fresh tutorial state")
	scene.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "witch"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(tutorials.active_key == "fight_2" and scene.heroes[2].visible and scene.hud.get_node("Portrait2").visible, "Fight two introduces Maro and shows the full three-person party")
	await dismiss_cards(tutorials)
	for actor in range(3):
		scene.menu.show_actions(scene.battle, actor, "skills")
		check(scene.menu._entries.size() == 3, "Each second-fight Skills page shows two moves plus Back")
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
	check(await await_card(scene, "instrument_piano"), "A skipped piano lesson can still be learned in the second fight")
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
	check(scene.battle.party.size() == 3 and scene.battle.unlocked_actions(2).size() == 4, "Restart preserves the stage-two party and skill limits")
	scene.queue_free()
	await create_timer(0.2).timeout
	print("Progression and tutorials: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
