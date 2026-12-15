extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await Helpers.settle(self)

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	var map = load("res://scenes/maps/overworld_map_1.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	await Helpers.settle(self)
	map.get_node("static_enemy_1").body_entered.emit(map.get_node("Warrior"))
	await Helpers.settle(self)
	var scene = current_scene
	scene.victory_return_delay = 0.35
	check(scene.debug_controls.visible and scene.debug_controls.is_enabled(), "Debug build exposes the authored test button")
	scene.debug_controls.enabled = false
	scene.debug_controls.set_phase("select")
	await key(KEY_F9)
	check(scene.phase == "select" and not scene.debug_controls.visible, "Disabled test controls cannot skip")
	scene.debug_controls.enabled = true
	scene.debug_controls.set_phase("select")
	for actor in range(3):
		scene.choose_action(0)
	check(scene.phase == "rhythm" and not scene.debug_controls.visible, "Test button hides during performance")
	await key(KEY_F9)
	check(scene.phase == "victory" and scene.battle.enemy.hp == 0, "F9 reaches victory even when rhythm input normally consumes keys")
	check(not scene.rhythm.active and scene.performance_notes.phase == "idle" and scene.effects.get_child_count() == 0, "Skip cancels rhythm, charge, and effects")
	check(scene.menu.page == "hidden" and not scene.menu.get_node("Outcome").visible and scene.menu.buttons.is_empty(), "Victory has no popup or replay/practice buttons")
	scene.refresh_bindings()
	check(not scene.menu.get_node("Outcome").visible, "Refreshing controls cannot reopen a victory popup")
	await key(KEY_R)
	await key(KEY_F8)
	check(current_scene == scene and scene.phase == "victory", "Victory ignores replay and practice shortcuts during map return")
	await create_timer(0.45).timeout
	check(current_scene.scene_file_path == "res://scenes/maps/overworld_map_1.tscn" and not current_scene.has_node("static_enemy_1"), "Test skip uses the normal map return and clears the encounter")
	current_scene.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	scene.victory_return_delay = 0.25
	# Cancel a real charged attack while its rules callback is still waiting for arrival.
	for actor in range(3):
		scene.choose_action(1)
	Helpers.perfect(scene.rhythm)
	for tick in range(200):
		if scene.performance_notes.phase == "release":
			break
		await create_timer(0.01).timeout
	check(scene.performance_notes.phase == "release", "Flight-cancellation reaches a charged attack: %s / %s" % [scene.phase, scene.performance_notes.phase])
	await key(KEY_F9)
	check(scene.battle.party[0].mp == 24 and scene.history.size() == 1, "Skipping in flight prevents the old skill from spending MP or recording a result")
	await create_timer(0.55).timeout
	check(current_scene.scene_file_path == "res://scenes/maps/overworld_map_1.tscn", "Skipping in flight returns safely without stale callbacks")
	current_scene.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var shell = root.get_node("GameShell")
	shell.open_menu()
	scene.skip_battle()
	check(scene.phase == "select", "Test skip respects global pause")
	shell.resume_game(false)
	for hero in scene.battle.party:
		hero.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	check(scene.menu.get_node("Outcome").visible and scene.menu.page == "outcome", "Defeat retains its retry menu")
	scene.restart()
	scene.debug_controls.skip_button.pressed.emit()
	check(scene.phase == "victory", "The authored test button triggers the same skip")
	scene.restart()
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.2).timeout
	print("Skip battle: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
