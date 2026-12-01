extends SceneTree
## Inspect all icon states and both direction colors in the real combat scene.
const Helpers = preload("res://tests/combat_test_helpers.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_statuses_%s.png" % label)

func run() -> void:
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	for hero in scene.battle.party:
		hero.shield = 34
		hero.guard = true
		hero.guard_strength = 0.75
		scene.battle.change_speed(hero, "haste", 4)
		scene.battle.change_speed(hero, "slow", 3)
	var enemy: Dictionary = scene.battle.enemy
	enemy.hp = 420
	enemy.shield = 120
	enemy.charging = true
	enemy.burn = 18
	enemy.burn_turns = 2
	enemy.exposed = 0.25
	enemy.exposed_turns = 2
	enemy.stagger_turns = 1
	scene.battle.change_speed(enemy, "slow", 4)
	await shot("cards")
	scene.restart()
	scene.choose_action(0)
	scene.choose_action(0)
	scene.choose_action(0)
	Helpers.prepare(scene.rhythm)
	scene.rhythm.preparation_left = 0
	scene.rhythm.time = 1.1
	scene.rhythm.paused = true
	scene.rhythm.queue_redraw()
	await shot("strums")
	scene.rhythm.paused = false
	scene.restart()
	# Exercise the two non-attack presentation branches without running a whole fight.
	scene.battle.round_number = 4
	scene.battle.turn_cursor = 3
	scene._enemy_turn()
	await create_timer(0.5).timeout
	await shot("ward")
	scene.restart()
	scene.battle.round_number = 5
	scene.battle.turn_cursor = 3
	scene._enemy_turn()
	await create_timer(0.5).timeout
	await shot("charge")
	scene.restart()
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.2).timeout
	quit()
