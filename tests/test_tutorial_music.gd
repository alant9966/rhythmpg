extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0
func _initialize():
	call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func dismiss(tutorials):
	while not tutorials.active_key.is_empty():
		tutorials.advance()
		await process_frame
func run():
	root.get_node("Story").enabled = false
	var tutorials = root.get_node("Tutorials")
	var shell = root.get_node("GameShell")
	tutorials.seen.clear()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(paused and tutorials.active_key == "fight_1", "The opening tutorial still freezes gameplay")
	check(not scene.audio.music.stream_paused and scene.audio.music.playing, "Tutorial music remains playing")
	check(is_equal_approx(scene.audio.music.volume_db, -23), "Tutorial BGM is ducked by 10 dB")
	scene.audio.music.seek(scene.audio.song.loop_seconds() - .5)
	await create_timer(.2).timeout
	var before: float = scene.audio.song_time()
	await create_timer(.6).timeout
	check(scene.audio._loops >= 1 and absf(scene.audio.song_time() - before - .6) < .15, "The paused-game music clock tracks a native loop")
	check(scene.battle.round_number == 1 and scene.rhythm.session.notes.is_empty(), "Reading the intro cannot advance combat or load notes")
	await dismiss(tutorials)
	check(not paused and is_equal_approx(scene.audio.music.volume_db, -13), "Dismissing cards restores the prior music volume")
	scene.choose_action(0)
	await create_timer(scene.focus.zoom_in_seconds + scene.focus.hud_fade_seconds + .15).timeout
	check(tutorials.active_key == "instrument_guitar" and paused, "Instrument teaching appears before gameplay")
	check(not scene.rhythm.song_scheduled and scene.rhythm.session.notes.is_empty(), "No playable beatmap is loaded behind the lesson")
	check(is_equal_approx(scene.audio.music.volume_db, -25), "A performance tutorial ducks from its existing performance volume")
	before = scene.audio.song_time()
	await create_timer(.2).timeout
	check(scene.audio.song_time() > before and scene.rhythm.session.notes.is_empty(), "Music advances while notes remain unloaded")
	await dismiss(tutorials)
	check(scene.rhythm.song_scheduled and absf(scene.rhythm.song_origin - scene.audio.song_time() - 2) < .08, "Dismissal selects a fresh segment from the current audible clock")
	check(scene.rhythm.session.notes[0].time >= scene.rhythm.travel_seconds(), "The first target retains full reading time")
	check(is_equal_approx(scene.audio.music.volume_db, -15), "The exact pre-tutorial performance volume is restored")
	shell.open_menu()
	before = scene.audio.song_time()
	await create_timer(.2).timeout
	check(scene.audio.music.stream_paused and scene.audio.song_time() == before, "The ordinary pause menu retains its original full audio pause")
	shell.resume_game(false)
	scene.restart()
	scene.queue_free()
	await create_timer(.3).timeout
	print("Tutorial music: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
