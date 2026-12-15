extends SceneTree
## Exercise the nested menu, shared items, stat effects, and older save migration.
const Rules = preload("res://combat/battle_state.gd")
const Save = preload("res://combat/battle_save.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func key(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

func activate(scene: Node, row: int) -> void:
	scene.menu.buttons[row].pressed.emit()
	await Helpers.settle(self)

func check_rules() -> void:
	var state := Rules.new()
	state.party[0].strength = 999
	state.party[0].intelligence = 999
	state.party[0].luck = 999
	check(state.apply_player(0, state.actions(0)[0], -1, 0.5).amount == 36, "Placeholder STR, INT and LUK do not change melee damage")
	state.turn_cursor = 1
	state.party[1].intelligence = 999
	check(state.apply_player(1, state.actions(1)[0], -1, 0.5).amount == 42, "Placeholder INT does not change magic damage")
	state = Rules.new()
	state.party[0].defense = 0
	state.turn_cursor = 3
	var unarmored: int = state.apply_enemy().hits[0].amount
	state = Rules.new()
	state.party[0].defense = 20
	state.turn_cursor = 3
	check(unarmored == state.enemy.attack and state.apply_enemy().hits[0].amount == state.enemy.attack - 20, "Increasing DEF reduces actual enemy damage")
	state = Rules.new()
	state.party[1].dexterity = 99
	check(state.display_action_order()[0] == 1, "DEX drives action order")
	state.party[0].mp = 0
	state.apply_player(0, state.actions(0)[5], 0, 0)
	check(state.party[0].mp == 12 and state.mp_potions == 1, "MP potion restores mana even without a rhythm score")
	state.party[1].hp = 0
	check(state.apply_player(0, state.actions(0)[5], 1, 0).is_empty() and state.mp_potions == 1, "MP potion cannot revive or be spent on a fallen ally")
	state.party[0].mp = 23
	state.apply_player(0, state.actions(0)[5], 0, 0)
	check(state.party[0].mp == 24 and state.mp_potions == 0, "MP restoration respects maximum MP")
	state = Rules.new()
	state.queue_action(0, state.actions(0)[5], 0)
	state.queue_action(1, state.actions(1)[5], 1)
	check(state.available_item("ether") == 0 and not state.can_plan(2, state.actions(2)[5]), "All allies reserve from one shared MP potion supply")
	check(state.undo_previous_plan() and state.turn_cursor == 1 and state.available_item("ether") == 1 and state.mp_potions == 2, "Undo releases a reservation without spending or refunding resources")
	var saved := Save.capture(state, [], [])
	check(Save.is_valid(saved), "A plan with a reserved MP potion is saveable")
	saved.mp_potions = 0
	check(not Save.is_valid(saved), "Save validation rejects overbooked MP potions")
	state = Rules.new()
	state.party[0].defense = 25
	state.party[1].dexterity = 18
	state.mp_potions = 1
	saved = JSON.parse_string(JSON.stringify(Save.capture(state, [], [])))
	check(Save.is_valid(saved), "New stats and inventory survive JSON serialization")
	var restored := Rules.new()
	Save.restore(restored, saved)
	check(restored.party[0].defense == 25 and restored.party[1].dexterity == 18 and restored.mp_potions == 1, "Save restore retains DEF, DEX, and shared MP supply")
	# Older saves had speed instead of DEX, and no placeholder stats or MP supply.
	saved.erase("mp_potions")
	for entity in saved.party + [saved.enemy]:
		entity.speed = entity.dexterity
		entity.erase("dexterity")
		for field in ["strength", "intelligence", "luck"]:
			entity.erase(field)
	check(Save.is_valid(saved), "Old speed-only saves remain readable")
	Save.restore(restored, saved)
	check(restored.party[1].dexterity == 18 and restored.party[0].strength == 24 and restored.mp_potions == 2, "Legacy migration supplies new defaults and maps speed to DEX")

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	check_rules()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var menu: Control = scene.menu
	var details: Control = scene.hud.details
	var names: Array[String] = []
	for row in menu.rows:
		names.append(row.command_name)
	check(names == ["Skills", "Stats", "Items", "Equipment", "Back"], "Default menu has the five requested sections")
	check(scene.hud.shows_party_cards() and scene.hud.get_node("Portrait0").visible and not details.visible, "Main menu keeps the existing party cards")
	check(menu.rows[4].disabled and not scene.battle.undo_previous_plan(), "The first character has no earlier action to undo")
	var row_ids: Array[int] = []
	for row in menu.rows:
		row_ids.append(row.get_instance_id())

	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(menu.page == "stats" and details.visible and details.summary.text.contains("DEF") and details.summary.text.contains("DEX"), "Keyboard navigation opens the character's detailed stats")
	check(details.position.is_equal_approx(Vector2(382, 553)) and details.size.x <= 778, "Details stay in the right-hand lower panel")
	check(details.summary.get_content_height() <= details.summary.size.y, "The complete stat summary fits without clipping")
	check(not scene.hud.get_node("Portrait0").visible and details.summary.text.contains("display-only"), "Stats replaces cards and explains the placeholder stats")
	await key(KEY_BACKSPACE)
	check(menu.page == "main" and scene.battle.turn_cursor == 0, "Back exits stats without recording an action")
	await key(KEY_1)
	check(menu.page == "skills" and menu.rows[0].has_focus() and details.title.text == "Downstroke", "Skills opens with its first skill focused and described")
	check(details.summary.text.contains("MP cost") and details.summary.text.contains("Damage") and details.summary.text.contains("Effects"), "Skill detail includes damage, MP cost, and status effects")
	var motion := InputEventMouseMotion.new()
	motion.position = menu.rows[1].get_global_rect().get_center()
	root.push_input(motion, true)
	await Helpers.settle(self)
	check(details.title.text == "Rending Riff" and details.summary.text.contains("DEX"), "Hovering a skill updates the detailed preview")
	scene.battle.party[0].mp = 0
	menu.refresh_bindings()
	await Helpers.settle(self)
	await key(KEY_DOWN)
	check(menu.rows[3].has_focus(), "Arrow navigation skips unaffordable skills")
	scene.battle.party[0].mp = 24
	await key(KEY_BACKSPACE)
	await activate(scene, 3)
	var defense_before: int = scene.battle.party[0].defense
	check(menu.page == "equipment" and details.title.text == "Bronze Longsword", "Equipment opens the current character's default loadout")
	await key(KEY_DOWN)
	check(details.title.text == "Bronze Helm" and details.summary.text.contains("DEF:  +2"), "Equipment shows its description and listed bonuses")
	# Inspect-only rows still focus, but a real mouse press must not activate or depress them.
	var equipment_row: Button = scene.menu.rows[1]
	var clicks: Array[bool] = []
	var record_click := func(): clicks.append(true)
	equipment_row.pressed.connect(record_click)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = equipment_row.get_global_transform_with_canvas() * (equipment_row.size * 0.5)
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	check(equipment_row.has_focus() and not equipment_row.is_pressed(), "Equipment remains highlighted without a pressed state")
	press.pressed = false
	root.push_input(press, true)
	await process_frame
	check(clicks.is_empty() and details.title.text == "Bronze Helm", "Clicking equipment does not activate it or change its preview")
	equipment_row.pressed.disconnect(record_click)
	check(scene.battle.party[0].defense == defense_before and scene.battle.queued_actions.is_empty(), "Inspecting equipment applies no bonuses and consumes no action")
	await key(KEY_BACKSPACE)
	await activate(scene, 0)
	check(not menu.rows[0].inspect_only and menu.rows[0].button_mask == MOUSE_BUTTON_MASK_LEFT, "Leaving equipment restores clickable skill rows")
	await activate(scene, 0)
	check(scene.battle.turn_cursor == 1 and menu.page == "main", "Choosing a skill advances to the next character's main menu")
	await activate(scene, 4)
	check(scene.battle.turn_cursor == 0 and scene.battle.queued_actions.is_empty() and menu.page == "main", "Main Back returns to the previous character and releases their plan")
	await activate(scene, 2)
	check(menu.page == "items" and details.title.text == "HP Potion" and details.summary.text.contains("Party supply"), "Items opens the shared consumable descriptions")
	await activate(scene, 1)
	check(scene.phase == "target" and scene.hud.shows_party_cards(), "Choosing an item restores party cards for targeting")
	await key(KEY_BACKSPACE)
	check(scene.phase == "select" and menu.page == "items", "Target Back returns to the originating item submenu")
	scene.battle.party[0].mp = 0
	await activate(scene, 1)
	await activate(scene, 0)
	check(scene.battle.turn_cursor == 1 and scene.battle.available_item("ether") == 1 and scene.battle.mp_potions == 2, "Selecting an item reserves shared supply without using it yet")
	scene.choose_action(3)
	scene.choose_action(3)
	check(scene.phase == "resolve" and scene.battle.party[0].mp == 12 and scene.battle.mp_potions == 1 and scene.resonance.is_empty(), "The queued MP potion executes without starting a rhythm challenge")
	check(await Helpers.finish_round(scene), "A round mixing consumables and rhythm skills completes normally")
	var snapshot: Dictionary = scene.make_save()
	scene.restore_save(snapshot)
	await Helpers.settle(self)
	check(menu.page == "main" and scene.battle.mp_potions == 1, "Loading preserves inventory and reopens the main menu")
	# Check every skill's layout, including longer two-line support descriptions.
	for actor in range(scene.battle.party.size()):
		scene.battle.turn_cursor = actor
		menu.show_actions(scene.battle, actor, "skills")
		for index in range(4):
			menu._highlight(index)
			await Helpers.settle(self)
			check(details.summary.get_content_height() <= details.summary.size.y, "Full skill summary fits: " + str(scene.battle.actions(actor)[index].name))
	for index in range(menu.rows.size()):
		check(menu.rows[index].get_instance_id() == row_ids[index], "Navigation and loading reuse the same editor-authored row")
	scene.audio.music.stop()
	scene.rhythm.cancel()
	scene.queue_free()
	await create_timer(0.1).timeout
	print("Battle menu checks: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)
