extends SceneTree
## Capture the countdown, earned notes, hit bursts, and outgoing attack volley.
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/preview_response_%s.png" % name)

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
		rhythm.hit_feedback.set_process(false)
		rhythm.hit_feedback.countdown_left = 2.0
		rhythm.hit_feedback.show()
		if actor == 0:
			await shot("countdown")
		rhythm.preparation_left = 0
		rhythm.hit_feedback.countdown_left = 0
		for index in range(6):
			var note: Dictionary = rhythm.session.notes[index]
			rhythm.time = note.time
			if actor == 2:
				rhythm.session.click(note.time, Circles.COMBAT_AREA.position + note.position * Circles.COMBAT_AREA.size, Circles.COMBAT_AREA)
			else:
				var lane := 0
				while actor == 1 and (1 << lane) != int(note.mask):
					lane += 1
				rhythm.session.press(note.time, lane, note.mask, note.direction)
			await create_timer(0.12).timeout
		# Keep only the latest burst visible in this still, at the top of its text swell.
		rhythm.hit_feedback.bursts = rhythm.hit_feedback.bursts.slice(-1)
		rhythm.hit_feedback.bursts[0].age = 0.06
		rhythm.hit_feedback.message_age = 0.08
		rhythm.queue_redraw()
		rhythm.hit_feedback.queue_redraw()
		await shot(rhythm.instrument)
		if actor == 0:
			scene.performance_notes.hold_charge()
			await create_timer(0.3).timeout
			scene.performance_notes.release_attack("rend", true)
			rhythm.begin_outro()
			await create_timer(0.23).timeout
			await shot("volley")
		scene.restart()
		scene.audio.music.stop()
		scene.queue_free()
		await create_timer(0.15).timeout
	quit()
