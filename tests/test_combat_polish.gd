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
	Helpers.use_full_kits(self)
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var music_stream = scene.audio.music.stream
	for name in ["strike", "magic", "fire", "thunder", "shield", "guard", "heal", "charge", "break"]:
		scene.effects.burst(name, Vector2(300,350), 1.5, Color("ffd28a"))
	check(scene.effects.get_child_count() == 9, "Each procedural accent spawns one bounded effect node")
	for name in scene.audio.combat_sounds:
		var clip = scene.audio.combat_sounds[name]
		check(clip is AudioStreamWAV and clip.get_length() > .15 and clip.get_length() <= .75, "Combat accents are short, valid, original PCM clips")
		scene.audio.play_combat(name, true)
	check(scene.audio.combat_voices.size() == 6 and scene.audio.combat_voices.all(func(voice): return voice.volume_db <= -16), "Polyphony and peak playback gain are bounded")
	check(scene.audio.music.stream == music_stream and scene.audio.music.pitch_scale == 1, "Combat accents do not replace or retime BGM")
	var age: float = scene.effects.get_child(0).age
	root.get_node("GameShell").open_menu()
	await create_timer(.1).timeout
	check(scene.effects.get_child(0).age == age, "Combat particles freeze with gameplay")
	root.get_node("GameShell").resume_game(false)
	scene.restart()
	await Helpers.settle(self)
	check(scene.effects.get_child_count() == 0 and scene.audio.combat_voices.all(func(voice): return not voice.playing), "Restart clears every effect and stops accent tails")
	scene.battle.party[0].guard = true
	scene.battle.party[0].guard_strength = 1.0
	scene.battle.turn_cursor = scene.battle.party.size()
	var announced: Dictionary = scene.battle.intent()
	var blocked: Dictionary = scene.battle.apply_enemy()
	await scene.presentation.play_enemy(blocked, announced, false)
	check(scene.heroes[0].flash == 0 and scene.heroes[0].motion == scene.heroes[0].Motion.GUARD, "A full block shows a defensive pose rather than a false injury flash")
	scene.restart()
	await Helpers.settle(self)
	scene.feedback.show_popup("100", Vector2(300,300), Color.WHITE)
	scene.feedback.show_popup("SHIELD", Vector2(300,300), Color.WHITE)
	check(scene.feedback.popups[0].position.y - scene.feedback.popups[1].position.y >= 24, "Stacked damage/status labels stay apart")
	scene.effects.burst("magic", Vector2(300,350))
	await create_timer(.8).timeout
	check(scene.effects.get_child_count() == 0, "Transient accents clean themselves up")
	scene.queue_free()
	await create_timer(.25).timeout
	print("Combat polish: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
