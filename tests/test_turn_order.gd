extends SceneTree
## Rules and scene checks for the live, editor-authored turn-order display.
const Rules = preload("res://combat/battle_state.gd")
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

func plan_all(state: BattleState, choices: Array = [0, 0, 0]) -> void:
	for actor in range(state.party.size()):
		if state.party[actor].hp > 0:
			state.queue_action(actor, state.actions(actor)[choices[actor]], -1)
	state.begin_resolution()

func at_slots(strip: Control, order: Array) -> bool:
	for actor in range(strip.icons.size()):
		var slot: int = order.find(actor)
		if strip.icons[actor].visible != (slot >= 0):
			return false
		if slot >= 0 and not strip.icons[actor].position.is_equal_approx(Vector2(slot * strip.slot_spacing, 0)):
			return false
	return true

func check_rules() -> void:
	var state := Rules.new()
	check(state.display_action_order() == [0, 3, 1, 2], "Planning includes the enemy in speed order")
	plan_all(state, [1, 0, 0])
	var before: Array = state.resolution_queue.duplicate(true)
	state.display_action_order()
	state.display_action_order()
	check(state.resolution_index == 0 and state.resolution_queue == before and state.turn_cursor == 2, "Reading the display does not consume or reorder the real queue")
	check(state.take_next_action().actor == 0, "Rowan commits the first action")
	state.apply_player(0, state.actions(0)[1], -1, 0.5)
	check(state.display_action_order() == [0, 1, 3, 2], "Rending Riff moves only waiting combatants while Rowan stays first")
	check(state.take_next_action().actor == 1 and state.display_action_order() == [1, 3, 2], "The next real action matches the preview and removes the previous actor")
	state.change_speed(state.enemy, "haste", 100)
	check(state.display_action_order() == [1, 3, 2], "Even a much faster enemy cannot interrupt a committed action")
	check(state.take_next_action().actor == 3 and state.display_action_order() == [3, 2], "Already acted allies cannot reappear in the strip")
	state.party[2].hp = 0
	check(state.display_action_order() == [3], "An ally killed while waiting disappears from the preview")
	check(state.take_next_action().is_empty(), "Fallen pending ally is also skipped by actual execution")

	state = Rules.new()
	state.party[2].dexterity = 20
	plan_all(state, [0, 0, 2])
	state.take_next_action()
	state.apply_player(2, state.actions(2)[2], -1, 1.0)
	check(state.display_action_order() == [2, 0, 1, 3], "Rallying Beat hastes waiting allies ahead of the enemy")
	check(state.take_next_action().actor == 0 and state.take_next_action().actor == 1 and state.take_next_action().actor == 3, "Execution shares the haste preview's order")
	check(state.take_next_action().is_empty(), "Haste grants no extra action")
	state.finish_round()
	check(state.display_action_order() == [2, 0, 1, 3], "The new round restores all living combatants to the preview")
	state.finish_round()
	state.finish_round()
	check(state.party[1].haste == 0 and state.display_action_order() == [2, 0, 3, 1], "Expired haste restores the correct base-speed order")

	state = Rules.new()
	for hero in state.party:
		hero.dexterity = 13
	check(state.display_action_order() == [0, 1, 2, 3], "Equal speeds use the same stable actor-ID tie break")
	plan_all(state)
	check(state.take_next_action().actor == 0, "Execution agrees with the tie preview")
	state.outcome = "victory"
	check(state.display_action_order().is_empty(), "Finished encounters have no upcoming actions")

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	check_rules()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var strip: Control = scene.hud.turn_order
	check(strip.get_parent() == scene.hud and strip.get_child_count() == 4, "The strip reuses four authored icons under the fading HUD")
	check(strip.icons[0] == strip.get_node("Rowan") and strip.icons[3] == strip.get_node("Warden"), "Inspector references map icons to combatant IDs")
	check(at_slots(strip, [0, 3, 1, 2]), "Initial positions show the default order without an entrance animation")
	check(scene.menu.buttons[0].has_focus(), "The first main-menu option receives default keyboard focus")
	for icon in strip.icons:
		check(icon.get_node("Mask").clip_children == CanvasItem.CLIP_CHILDREN_AND_DRAW and icon.get_node("Mask/Portrait").texture != null, "Each icon has an authored circular mask and portrait")
	for button in scene.menu.buttons.slice(5):
		check(not button.get_global_rect().intersects(strip.get_global_rect()), "Utility buttons do not overlap the turn strip")

	# Use the real HUD update path, not a manual list passed into the display.
	scene.battle.change_speed(scene.battle.enemy, "slow", 4)
	scene.hud._process(0)
	var motion: Tween = strip._motion
	check(motion != null and motion.is_valid(), "Changed speed starts a swap animation")
	strip.refresh(scene.battle)
	check(strip._motion == motion, "Unchanged frames do not restart the swap")
	motion.custom_step(strip.move_seconds * 0.5)
	var boss: Control = strip.icons[3]
	check(boss.position.x > 56 and boss.position.x < 168 and boss.position.y > 0, "Slowed boss arcs toward its later slot instead of teleporting")

	var shell = root.get_node("GameShell")
	shell.open_menu()
	var paused_position := boss.position
	await create_timer(0.08).timeout
	check(boss.position.is_equal_approx(paused_position), "Pause freezes icon movement")
	shell.resume_game(false)
	motion.custom_step(strip.move_seconds)
	check(at_slots(strip, [0, 1, 2, 3]), "Boss and displaced allies settle into the slowed order")

	# Interrupt a swap to verify that rapid changes start from current positions.
	scene.battle.enemy.slow = 0
	strip.refresh(scene.battle)
	strip._motion.custom_step(strip.move_seconds * 0.3)
	check(boss.position.y < 0, "A combatant gaining an earlier slot arcs upward")
	var interrupted_position := boss.position
	scene.battle.enemy.dexterity = 99
	strip.refresh(scene.battle)
	check(boss.position.is_equal_approx(interrupted_position), "A second speed change does not snap an in-flight icon")
	strip._motion.custom_step(strip.move_seconds + 0.01)
	check(at_slots(strip, [3, 0, 1, 2]), "Interrupted swap reaches the latest speed order")
	scene.restart()
	check(at_slots(strip, [0, 3, 1, 2]) and strip._motion == null, "Restart immediately restores clean positions and cancels old motion")

	scene.battle.change_speed(scene.battle.party[1], "haste", 4)
	scene._show_commands()
	var saved: Dictionary = scene.make_save()
	scene.restore_save(saved)
	check(at_slots(strip, [1, 0, 3, 2]), "Loading a save immediately restores its speed order")
	scene.battle.party[2].hp = 0
	scene.hud._process(0)
	check(not strip.icons[2].visible, "Fallen allies disappear from the scene display")
	scene.battle.party[2].hp = 55
	scene.hud._process(0)
	check(strip.icons[2].visible, "A revived ally can return to the planning preview")

	# Rapid menu changes must not focus a skill row that has already been removed.
	scene.restart()
	scene.choose_action(0)
	scene.choose_action(2)
	await Helpers.settle(self)
	check(scene.phase == "target" and root.gui_get_focus_owner() in scene.menu.buttons, "Deferred skill focus cannot leak into a newer target menu")

	# Finish a genuine rhythm action and verify that its slow reaches the display.
	scene.restart()
	scene.choose_action(1)
	scene.choose_action(0)
	scene.choose_action(0)
	Helpers.perfect(scene.rhythm)
	await create_timer(scene.focus.zoom_out_seconds + scene.focus.hud_fade_seconds + scene.performance_notes.release_effect.windup_seconds + scene.performance_notes.release_effect.flight_seconds + 0.05).timeout
	check(scene.phase == "resolve" and scene.battle.enemy.slow == 4 and strip._last_order == [0, 1, 2, 3], "A completed Rending Riff updates the strip through normal combat flow")
	check(await Helpers.finish_round(scene) and scene.battle.round_number == 2, "The displayed queue still completes one action per combatant")
	check(strip._last_order == [0, 1, 2, 3], "The next planning round displays all four icons with the remaining slow")
	scene.battle.enemy.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	scene.hud._process(0)
	check(not strip.visible and strip._motion == null, "Victory hides the strip and stops its animations")
	scene.restart()
	for hero in scene.battle.party:
		hero.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	scene.hud._process(0)
	check(not strip.visible, "Defeat also hides the strip")
	scene.audio.music.stop()
	scene.rhythm.cancel()
	scene.queue_free()
	await create_timer(0.1).timeout
	print("Turn order checks: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)
