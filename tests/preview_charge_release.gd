extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_charge_%s.png" % label)

func run() -> void:
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	for actor in range(3):
		scene.restart()
		for hero in scene.battle.party:
			hero.dexterity = 1
		scene.battle.enemy.dexterity = 1
		scene.battle.party[actor].dexterity = 50
		for index in range(3):
			scene.choose_action(1 if index == actor else 3)
		Helpers.perfect(scene.rhythm)
		var mode: String = scene.battle.party[actor].instrument
		await create_timer(0.25).timeout
		await shot(mode + "_charge")
		await create_timer(scene.focus.zoom_out_seconds + scene.performance_notes.release_effect.windup_seconds + 0.09).timeout
		await shot(mode + "_release")
		await create_timer(0.22).timeout
		await shot(mode + "_impact")
	scene.restart()
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.2).timeout
	quit()
