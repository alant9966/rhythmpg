extends SceneTree
## Render the authored portraits and capture an intermediate speed-change swap.
const Helpers = preload("res://tests/combat_test_helpers.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_turn_order_%s.png" % label)

func run() -> void:
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	await shot("initial")
	scene.battle.change_speed(scene.battle.enemy, "slow", 4)
	scene.hud.turn_order.refresh(scene.battle)
	var motion: Tween = scene.hud.turn_order._motion
	motion.pause()
	motion.custom_step(scene.hud.turn_order.move_seconds * 0.5)
	await shot("swapping")
	motion.custom_step(scene.hud.turn_order.move_seconds)
	await shot("slowed")
	# Also inspect the strip and viewport fitting in a narrower window.
	root.size = Vector2i(1200, 800)
	await shot("narrow")
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.1).timeout
	quit()
