extends SceneTree
## Optional visual review using the real popup scene and production progression settings.
const Helpers = preload("res://tests/combat_test_helpers.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_progression_%s.png" % name)

func run() -> void:
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	await shot("intro")
	var tutorials = root.get_node("Tutorials")
	while not tutorials.active_key.is_empty():
		tutorials.advance()
	scene.menu.show_actions(scene.battle, 0, "skills")
	await shot("skills")
	scene.choose_action(0)
	scene.choose_action(0)
	await create_timer(scene.focus.zoom_in_seconds + scene.focus.hud_fade_seconds + 0.2).timeout
	await shot("guitar")
	tutorials.cancel_for_menu()
	scene.queue_free()
	await create_timer(0.2).timeout
	quit()
