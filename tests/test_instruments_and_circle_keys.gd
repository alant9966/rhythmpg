extends SceneTree
## Check authored instruments and D/F hits with a SubViewport virtual cursor.
## This exercises real input coordinates without moving the player's OS cursor.
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
var checks := 0
var failures := 0
var arena: SubViewport

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func key(code: int, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event

func aim(view: Control, logical: Vector2, combat: bool) -> void:
	var point := logical
	if combat:
		var zoom := minf(view.size.x / 1200.0, view.size.y / 800.0)
		point = (view.size - Vector2(1200, 800) * zoom) * 0.5 + logical * zoom
	var motion := InputEventMouseMotion.new()
	motion.position = view.get_global_transform_with_canvas() * point
	motion.global_position = motion.position
	view.get_viewport().push_input(motion, true)
	await process_frame

func note_center(note: Dictionary, area: Rect2) -> Vector2:
	return area.position + note.position * area.size

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	var shell = root.get_node("GameShell")
	shell.reset_bindings()
	var scene = load("res://scenes/combat.tscn").instantiate()
	arena = SubViewport.new()
	arena.size = Vector2i(1200, 800)
	root.add_child(arena)
	arena.add_child(scene)
	current_scene = arena
	await Helpers.settle(self)
	check(scene.hud.turn_order.position.y == 80, "Turn order sits in the former utility row")
	for button in scene.menu.utilities:
		check(button.position.y == 18 and not button.get_global_rect().intersects(scene.hud.turn_order.get_global_rect()), "Utility button sits above the icons without overlap")
	for actor in scene.heroes + [scene.foe]:
		check(not actor.has_node("GuitarProps") and not actor.has_node("PianoProps") and not actor.has_node("TimpaniProps"), "Old instrument drawings are removed")
	check(scene.heroes[2].instrument.visible and scene.heroes[2].instrument.texture.resource_path == "res://assets/instruments/Drum.png", "Maro uses the supplied drum sprite")
	for actor in scene.heroes:
		actor.dead = true
		actor._process(0)
		check(not actor.instrument.visible, "Fallen actor hides remaining instrument props")
		actor.dead = false
		actor._process(0)

	var rhythm: Control = scene.rhythm
	rhythm.start("timpani", "Keyboard check")
	rhythm.set_process(false)
	rhythm.audio.stop()
	var first: Dictionary = rhythm.session.notes[0]
	await aim(rhythm, note_center(first, Circles.COMBAT_AREA), true)
	rhythm.time = first.time
	rhythm._input(key(KEY_D))
	check(rhythm.session.perfect == 0 and rhythm.session.stray_inputs == 0, "Preparation ignores circle keys without penalty")
	rhythm.preparation_left = 0
	rhythm.gameplay_revealed = false
	rhythm._input(key(KEY_D))
	check(rhythm.session.perfect == 0, "Hidden rhythm gameplay cannot be hit with keys")
	rhythm.gameplay_revealed = true
	shell.open_menu()
	rhythm._input(key(KEY_D))
	check(rhythm.session.perfect == 0, "Pause blocks keyboard circle hits")
	shell.resume_game(false)
	rhythm._input(key(KEY_D))
	check(rhythm.session.perfect == 1, "D hits the circle under the cursor")
	rhythm._input(key(KEY_D, false))
	rhythm._input(key(KEY_D, true, true))
	check(rhythm.session.perfect == 1 and rhythm.session.stray_inputs == 0, "Release and key-repeat events cannot hit extra circles")
	var second: Dictionary = rhythm.session.notes[1]
	rhythm.time = second.time
	await aim(rhythm, note_center(second, Circles.COMBAT_AREA), true)
	rhythm._input(key(KEY_F))
	check(rhythm.session.perfect == 2, "F independently hits the next aimed circle")
	var third: Dictionary = rhythm.session.notes[2]
	rhythm.time = third.time
	await aim(rhythm, Circles.COMBAT_AREA.position + Vector2(1, 1), true)
	rhythm._input(key(KEY_D))
	check(rhythm.session.perfect == 2 and rhythm.session.stray_inputs == 1, "Keys do not auto-aim; wrong positions use the normal scoring penalty")
	check(shell.rebind("circle_1", KEY_G).is_empty(), "Circle hit keys can be remapped independently of piano and guitar")
	check(not shell.rebind("circle_2", KEY_G).is_empty(), "The two circle keys cannot be assigned the same key")
	await aim(rhythm, note_center(third, Circles.COMBAT_AREA), true)
	rhythm._input(key(KEY_D))
	check(rhythm.session.perfect == 2, "Old binding stops triggering a hit after remapping")
	rhythm._input(key(KEY_G))
	check(rhythm.session.perfect == 3, "Remapped circle key uses the same hit path")
	# Exercise both the combat root's fit and the inner rhythm playfield's fit.
	arena.size = Vector2i(1600, 900)
	await Helpers.settle(self)
	rhythm.size = Vector2(1500, 800)
	var fourth: Dictionary = rhythm.session.notes[3]
	rhythm.time = fourth.time
	await aim(rhythm, note_center(fourth, Circles.COMBAT_AREA), true)
	rhythm._input(key(KEY_F))
	check(rhythm.session.perfect == 4, "Circle keys aim correctly with resized and letterboxed canvases")
	rhythm.cancel()
	scene.audio.music.stop()
	scene.queue_free()
	await Helpers.settle(self)

	var lab = load("res://scenes/rhythm_lab.tscn").instantiate()
	arena.add_child(lab)
	await Helpers.settle(self)
	shell.reset_bindings()
	lab.start_performance("timpani")
	lab.set_process(false)
	lab.music.stop()
	lab.preparation_left = 0
	for index in range(2):
		var note: Dictionary = lab.session.notes[index]
		lab.song_time = note.time
		await aim(lab, note_center(note, Circles.PRACTICE_AREA), false)
		lab._input(key(KEY_D if index == 0 else KEY_F))
	check(lab.session.perfect == 2, "Rhythm Lab also supports both aimed D/F hits")
	var note: Dictionary = lab.session.notes[2]
	lab.song_time = note.time
	await aim(lab, note_center(note, Circles.PRACTICE_AREA), false)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = lab.get_global_transform_with_canvas() * note_center(note, Circles.PRACTICE_AREA)
	lab._input(click)
	check(lab.session.perfect == 3, "Mouse clicks still work alongside circle keys")
	lab.music.stop()
	lab.queue_free()
	arena.queue_free()
	await create_timer(0.1).timeout
	print("Instrument and circle-key checks: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)
