extends SceneTree
## Render each new page so text fit and the preserved party cards can be inspected.
const Helpers = preload("res://tests/combat_test_helpers.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_battle_menu_%s.png" % label)

func run() -> void:
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	for page in ["main", "skills", "stats", "items", "equipment"]:
		scene.menu.show_actions(scene.battle, 0, page)
		await Helpers.settle(self)
		await shot(page)
	scene.battle.turn_cursor = 1
	scene.menu.show_actions(scene.battle, 1, "skills")
	await Helpers.settle(self)
	scene.menu.rows[1].grab_focus()
	await shot("mage")
	scene.battle.turn_cursor = 2
	scene.menu.show_actions(scene.battle, 2, "skills")
	await Helpers.settle(self)
	scene.menu.rows[2].grab_focus()
	await shot("rally")
	root.size = Vector2i(1600, 900)
	scene.menu.show_actions(scene.battle, 2, "stats")
	await shot("wide")
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.1).timeout
	quit()
