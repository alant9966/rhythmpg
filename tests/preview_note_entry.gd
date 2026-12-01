extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Maps = preload("res://combat/combat_beatmaps.gd")
const Timing = preload("res://rhythm/rhythm_timing.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_entry_%s.png" % name)

func run() -> void:
	for actor in range(3):
		var scene = load("res://scenes/combat.tscn").instantiate()
		root.add_child(scene)
		current_scene = scene
		await Helpers.settle(self)
		scene.battle.turn_cursor = actor
		scene.selected_action = scene.battle.actions(actor)[1]
		scene.menu.clear()
		scene._start_performance()
		Helpers.prepare(scene.rhythm)
		var rhythm = scene.rhythm
		rhythm.set_process(false)
		rhythm.audio.stop()
		rhythm.preparation_left = 0
		rhythm.hit_feedback.countdown_left = 0
		var notes := Maps.chart(rhythm.instrument, rhythm.chord_mask, 2, "advanced")
		rhythm.session.setup(rhythm.instrument, notes)
		rhythm.time = notes[0].time - Timing.approach(rhythm.instrument) + 0.02
		rhythm.queue_redraw()
		await shot(rhythm.instrument + "_first")
		rhythm.time = notes[1].time - Timing.approach(rhythm.instrument) + 0.02
		rhythm.queue_redraw()
		await shot(rhythm.instrument + "_second")
		scene.restart()
		scene.audio.music.stop()
		scene.queue_free()
		await create_timer(0.1).timeout
	quit()
