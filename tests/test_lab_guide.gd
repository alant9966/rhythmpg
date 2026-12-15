extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run():
	root.get_node("Story").enabled = false
	var shell = root.get_node("GameShell")
	shell.reset_bindings()
	root.get_node("Tutorials").enabled = false
	var lab = load("res://scenes/rhythm_lab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await Helpers.settle(self)
	for mode in ["guitar", "piano", "timpani"]:
		lab.start_performance(mode)
		var before: float = lab.preparation_left
		lab._open_guide()
		await Helpers.settle(self)
		check(shell.is_open and paused and shell.page == "guide", "Lab opens a safely paused guide: " + mode)
		var guide = shell.content.get_child(2)
		check(guide.selected == {"guitar": 1, "piano": 2, "timpani": 3}[mode], "Guide starts at the current instrument")
		check(guide.body.get_child(0).mode == mode, "The matching instrument drawing is displayed")
		await create_timer(.08).timeout
		check(is_equal_approx(lab.preparation_left, before) and lab.session.missed == 0, "Reading the guide does not lose practice notes")
		for topic in range(guide.TOPICS.size()):
			guide.tabs[topic].pressed.emit()
			await Helpers.settle(self)
			check(guide.selected == topic and shell.guide_topic == topic, "Guide tabs update content and remember selection")
			check(guide.body.position.y + guide.body.size.y <= guide.size.y + 1, "The full lesson fits above the back button")
			check(shell.panel.size.y <= 660 and shell.panel.size.x <= 850, "Guide fits the shared menu canvas")
		shell.resume_game(false)
		check(not paused and lab.running, "Guide returns to the same attempt")
		lab._reset()
	check(shell.rebind("piano_1", KEY_Q).is_empty(), "Remapping is accepted")
	lab.refresh_bindings()
	lab._select("piano")
	lab._open_guide()
	await Helpers.settle(self)
	var guide = shell.content.get_child(2)
	check(guide.body.get_child(0).shell.key_name("piano_1") == "Q", "Instruction drawings use the player's current bindings")
	root.size = Vector2i(960, 640)
	await Helpers.settle(self)
	check(shell.layer.scale.is_equal_approx(lab.scale), "Lab and guide share the same window scaling")
	check(lab.get_global_rect().size.x <= root.get_visible_rect().size.x + 1, "The practice canvas stays inside the resized viewport")
	shell.resume_game(false)
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = shell.bindings.replay
	lab._input(event)
	check(lab.running and lab.results.is_empty() and lab.preparation_left > 0, "The replay shortcut starts a clean counted-in attempt")
	lab._set_muted(true)
	lab._reset()
	check(lab.voices.all(func(voice): return voice.volume_db == -80), "Reset preserves muted practice audio")
	check(lab.valid_save(lab.make_save()), "Updated lab still produces compatible saves")
	lab._set_muted(false)
	shell.reset_bindings()
	lab.queue_free()
	await create_timer(.2).timeout
	print("Lab and guide: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
