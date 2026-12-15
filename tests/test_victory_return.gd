extends SceneTree
## Win a real map encounter and make sure the restored map cannot retrigger it.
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

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	var map = load("res://scenes/maps/overworld_map_1.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	await Helpers.settle(self)
	var position := Vector2(704, 438)
	map.get_node("Warrior").position = position
	map.get_node("static_enemy_1").body_entered.emit(map.get_node("Warrior"))
	await Helpers.settle(self)
	var scene = current_scene
	check(scene.scene_file_path == "res://scenes/combat.tscn", "Encounter enters combat")
	scene.victory_return_delay = 0.25
	scene.battle.enemy.hp = 1
	for actor in range(3):
		scene.choose_action(0)
	Helpers.perfect(scene.rhythm)
	for tick in range(80):
		if scene.phase == "victory":
			break
		await create_timer(0.05).timeout
	check(scene.phase == "victory", "A real lethal action reaches the victory pose")
	check(scene.menu.page == "hidden" and not scene.menu.get_node("Outcome").visible, "Natural victory has no results popup or retry controls")
	var shell = root.get_node("GameShell")
	shell.open_menu()
	await create_timer(0.35).timeout
	check(current_scene == scene, "Pause freezes the victory return delay")
	shell.resume_game(false)
	await create_timer(0.4).timeout
	map = current_scene
	check(map.scene_file_path == "res://scenes/maps/overworld_map_1.tscn", "Victory returns to the originating map")
	check(map.get_node("Warrior").position.is_equal_approx(position), "Return restores the player's map position: %s" % map.get_node("Warrior").position)
	check(not map.has_node("static_enemy_1"), "Defeated enemy and its trigger are removed")
	check(map.get_node("OverworldMusic").playing and shell.current_scene() == map, "Map music and pause ownership resume")
	await create_timer(0.3).timeout
	check(current_scene == map, "Standing at the old encounter position does not restart combat")
	# A cancelled victory wait must not escape a restarted battle.
	map.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	scene.victory_return_delay = 0.25
	scene.battle.enemy.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	scene.restart()
	await create_timer(0.35).timeout
	check(current_scene == scene and scene.phase == "select", "Restart cancels an earlier victory return")
	for hero in scene.battle.party:
		hero.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	await create_timer(0.35).timeout
	check(current_scene == scene and scene.phase == "defeat", "Defeat keeps its existing retry flow")
	scene.restart()
	scene.battle.enemy.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	await create_timer(0.4).timeout
	check(current_scene.scene_file_path == "res://scenes/maps/overworld_map_1.tscn", "Standalone combat victory falls back to the first map")
	current_scene.queue_free()
	await create_timer(0.2).timeout
	print("Victory return: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
