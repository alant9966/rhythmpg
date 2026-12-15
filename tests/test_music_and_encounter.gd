extends SceneTree
## Verify saved map compatibility, real encounter entry, and song-linked combat audio.
const Enemy = preload("res://scenes/maps/enemy.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Sounds = preload("res://rhythm/hit_sounds.tres")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	var compatible := Node2D.new()
	compatible.set_script(Enemy)
	root.add_child(compatible)
	check(compatible.get_script() == Enemy, "Encounter script attaches to a native Node2D")
	compatible.queue_free()
	var shell = root.get_node("GameShell")
	var persistent_player: AudioStreamPlayer
	var prior_position := 0.0
	for name in ["overworld_map_1", "overworld_map_2", "overworld_map_3"]:
		var map = load("res://scenes/maps/%s.tscn" % name).instantiate()
		root.add_child(map)
		current_scene = map
		await Helpers.settle(self)
		var music: AudioStreamPlayer = root.get_node("WorldMusic").player
		check(music.playing and music.stream is AudioStreamWAV, name + " starts the field theme")
		check(music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, name + " loops natively")
		if persistent_player != null:
			check(music == persistent_player and music.get_playback_position() >= prior_position - .02, "Zone changes keep the same live transport and position")
		else:
			persistent_player = music
			music.seek(10.0)
		await create_timer(.1).timeout
		prior_position = music.get_playback_position()
		shell.open_menu()
		check(music.stream_paused, name + " music pauses with the game")
		shell.resume_game(false)
		check(not music.stream_paused, name + " music resumes")
		map.queue_free()
		await Helpers.settle(self)
	var map = load("res://scenes/maps/overworld_map_1.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	await Helpers.settle(self)
	var encounter = map.get_node("static_enemy_1")
	check(encounter.get_script() == Enemy and encounter.body_entered.is_connected(encounter._on_body_entered), "Authored Area2D uses the compatible encounter script")
	encounter._on_body_entered(map.get_node("borders"))
	check(not encounter._entering_combat, "Encounter ignores scenery")
	encounter.body_entered.emit(map.get_node("Warrior"))
	encounter.body_entered.emit(map.get_node("Warrior"))
	await Helpers.settle(self)
	await create_timer(0.1).timeout
	var scene = current_scene
	check(scene.scene_file_path == "res://scenes/combat.tscn", "A player entering the trigger loads combat once without a native-type error")
	check(scene.audio.music.playing and scene.audio.song.stream.resource_path == "res://audio/bgm/dungeon_theme_1.wav", "Combat plays the dungeon theme")
	var stream = scene.audio.music.stream
	for mode in ["piano", "guitar", "timpani"]:
		scene.rhythm.start(mode, "Audio test", 3, "", "advanced")
		check(scene.rhythm.audio.player.stream == null and scene.rhythm.song_clock == scene.audio, mode + " follows BGM without a separate silent clock")
		check(scene.rhythm.audio.samples == Sounds.samples, mode + " uses the light percussion set")
		scene.rhythm.audio.play_sample(0)
		check(scene.rhythm.audio.voices.any(func(voice): return voice.playing and voice.stream == Sounds.samples[0] and voice.pitch_scale == 1), mode + " hit plays percussion at its natural pitch")
		check(scene.audio.music.stream == stream and scene.audio.music.pitch_scale == 1.0, mode + " does not replace or retime background music")
	scene.rhythm.cancel()
	scene.audio.music.stop()
	scene.queue_free()
	await Helpers.settle(self)
	var lab = load("res://scenes/rhythm_lab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await Helpers.settle(self)
	lab.start_performance("guitar")
	check(lab.sounds == Sounds.samples and lab.music.stream == Sounds.timing_stream, "Practice removes pitched notes and metronome too")
	check(lab.get_node("BackgroundMusic").stream.resource_path == "res://audio/bgm/dungeon_theme_1.wav", "Practice plays independent dungeon BGM")
	lab._set_muted(true)
	check(lab.get_node("BackgroundMusic").volume_db == -80 and lab.voices.all(func(voice): return voice.volume_db == -80), "Practice mute covers BGM and percussion")
	var custom_chart: Array[Dictionary] = []
	lab.start_performance("piano", custom_chart, Sounds.timing_stream)
	check(lab.get_node("BackgroundMusic").stream_paused, "A custom backing suppresses competing default BGM")
	lab._reset()
	check(not lab.get_node("BackgroundMusic").stream_paused, "Reset restores independent practice BGM")
	lab.queue_free()
	await create_timer(0.2).timeout
	print("Music and encounter: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
