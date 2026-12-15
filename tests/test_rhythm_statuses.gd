extends SceneTree
const Rules = preload("res://combat/battle_state.gd")
const Effects = preload("res://combat/rhythm_statuses.gd")
const Save = preload("res://combat/battle_save.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Statuses = preload("res://combat/battle_statuses.gd")
const Songs = [preload("res://combat/beatmaps/warden_song.tres"), preload("res://combat/beatmaps/king_song.tres"), preload("res://combat/beatmaps/executioner_song.tres")]
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
var checks := 0
var failures := 0
func _initialize():
	call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run():
	root.get_node("Story").enabled = false
	var state := Rules.new()
	check(state.party[0].rhythm_effects.is_empty(), "The tutorial starts without rhythm modifiers")
	for profile in [Enemy.encounter, Enemy.witch]:
		check(profile.rotation.all(func(move): return move.rhythm_status.is_empty()), "The first two enemies do not inflict rhythm debuffs")
	state.encounter_id = "king"
	state.reset()
	state.round_number = 2
	state.turn_cursor = 3
	state.party[0].shield = 200
	state.apply_enemy()
	check(state.party[0].rhythm_effects.is_empty() and state.party[1].rhythm_effects.get("presto") == 1, "Shielding blocks rhythmic debuffs attached to HP damage")
	Effects.apply(state.party[1], "tone_deaf", 2)
	Effects.apply(state.party[1], "fogged")
	state.turn_cursor = 1
	state.apply_player(1, state.action_for(1, "heal"), 1, 0)
	check(state.party[1].rhythm_effects.has("tone_deaf"), "A missed heal cannot cleanse effects")
	state.apply_player(1, state.action_for(1, "heal"), 1, .65)
	check(state.party[1].rhythm_effects == {"clarity": 2}, "Mending cleanses and grants Clarity")
	check(not Effects.apply(state.party[1], "fogged"), "Clarity prevents new negative effects")
	Effects.consume(state.party[1])
	check(state.party[1].rhythm_effects.clarity == 1, "One performance spends one duration charge")
	Effects.consume(state.party[1])
	check(state.party[1].rhythm_effects.is_empty(), "The final performance expires the effect")
	Effects.apply(state.party[1], "tone_deaf")
	state.turn_cursor = 0
	state.apply_player(0, state.action_for(0, "tonic"), 1, 0.0)
	check(state.party[1].rhythm_effects.is_empty(), "HP potions cleanse without needing a rhythm score")
	Effects.apply(state.party[0], "presto")
	Effects.apply(state.party[0], "adagio", 2)
	check(not state.party[0].rhythm_effects.has("presto") and Effects.profile(state.party[0]).travel > 1, "Adagio replaces Presto rather than stacking speeds")
	state.turn_cursor = 0
	var snapshot := Save.capture(state, [], [])
	check(Save.is_valid(snapshot), "Rhythm status counters can be saved")
	var loaded := Rules.new()
	Save.restore(loaded, JSON.parse_string(JSON.stringify(snapshot)))
	check(loaded.party[0].rhythm_effects == state.party[0].rhythm_effects, "JSON saves restore status counters independently")
	for hero in snapshot.party:
		hero.erase("rhythm_effects")
	check(Save.is_valid(snapshot), "Older saves safely default to no rhythm effects")
	check(not Effects.valid({"presto": 100}) and not Effects.valid({"unknown": 1}) and not Effects.valid({"clarity": 1, "tone_deaf": 1}), "Malformed or conflicting effect saves are rejected")
	root.get_node("Tutorials").enabled = false
	var original_bus_count := AudioServer.bus_count
	var scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "executioner"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(AudioServer.bus_count == original_bus_count + 1, "Muffling has a dedicated battle bus")
	for song in Songs:
		for id in ["adagio", "presto", "fogged", "tone_deaf", "clarity"]:
			var hero: Dictionary = scene.battle.party[0]
			hero.rhythm_effects = {}
			Effects.apply(hero, id, 2)
			scene.rhythm.effect_profile = Effects.profile(hero)
			scene.audio.configure_song(song)
			for mode in ["guitar", "piano", "timpani"]:
				scene.rhythm.start(mode, "Status test", 3, "", "advanced")
				scene.rhythm.reveal_gameplay()
				var rhythm = scene.rhythm
				var baseline: float = preload("res://rhythm/rhythm_timing.gd").approach(mode)
				check(rhythm.travel_seconds() > baseline if id == "adagio" else rhythm.travel_seconds() < baseline if id == "presto" else is_equal_approx(rhythm.travel_seconds(), baseline), "Only tempo effects change visible travel speed")
				check(rhythm.note_color(Color.WHITE, 1.0).a < 1 if id == "fogged" else rhythm.note_color(Color.WHITE, 1.0).a == 1, "Fog dims distant notes without hiding controls")
				check(rhythm.note_color(Color.WHITE, .1).a == 1, "All notes are fully visible at their hit time")
				check(scene.audio.music.pitch_scale == 1 and rhythm.audio.voices.all(func(voice): return voice.pitch_scale == 1), "Statuses preserve song and hitsound pitch")
				var bus := AudioServer.get_bus_index(scene.audio.status_bus)
				check(AudioServer.is_bus_effect_enabled(bus, 0) == (id == "tone_deaf"), "Only Tone Deaf enables the muffle filter")
				var notes: Array[Dictionary] = rhythm.session.notes
				check(not notes.is_empty() and notes[0].time >= rhythm.travel_seconds() - .00001, "The first note gets its full modified reading time")
				for index in range(notes.size()):
					var note: Dictionary = notes[index]
					check(absf(note.song_time - rhythm.song_origin - note.time) < .00001, "Every altered visual still judges the unchanged BGM time")
					if mode == "timpani":
						for previous in range(index):
							if note.time - notes[previous].time <= rhythm.travel_seconds() + .14:
								check(((note.position - notes[previous].position) * Circles.COMBAT_AREA.size).length() >= 2 * Circles.RADIUS + 5.9, "Extended circle approach keeps simultaneously visible targets apart")
				rhythm.cancel()
				check(not AudioServer.is_bus_effect_enabled(bus, 0), "Cancel clears the filter immediately")
				rhythm.effect_profile = Effects.profile(hero)
	# The actual controller consumes only the performer, including a forfeited segment.
	scene.restart()
	Effects.apply(scene.battle.party[0], "tone_deaf", 2)
	Effects.apply(scene.battle.party[1], "adagio", 2)
	scene.choose_action(0)
	scene.choose_action(0)
	scene.choose_action(0)
	await create_timer(scene.focus.zoom_in_seconds + scene.focus.hud_fade_seconds + .1).timeout
	check(scene.rhythm.effect_profile.get("muffled", false), "The controller snapshots the current performer's statuses")
	scene.rhythm.resolve_now()
	await process_frame
	check(scene.battle.party[0].rhythm_effects.tone_deaf == 1 and scene.battle.party[1].rhythm_effects.adagio == 2, "Forfeit spends one performer charge and leaves allies unchanged")
	scene.restart()
	check(scene.battle.party.all(func(hero): return hero.rhythm_effects.is_empty()), "Retry clears all modifiers")
	scene.queue_free()
	await create_timer(.25).timeout
	check(AudioServer.bus_count == original_bus_count, "Closing the battle removes its private audio bus")
	var tutorials = root.get_node("Tutorials")
	tutorials.enabled = true
	tutorials.seen["fight_2"] = true
	tutorials.seen["instrument_guitar"] = true
	scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "witch"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	Effects.apply(scene.battle.party[0], "adagio")
	scene.choose_action(0)
	scene.choose_action(0)
	await create_timer(scene.focus.zoom_in_seconds + scene.focus.hud_fade_seconds + .1).timeout
	check(tutorials.active_key == "rhythm_adagio" and paused, "Fight two teaches only the gentle positive effect")
	check(not tutorials.cards[0].body.contains("Tone Deaf"), "The early lesson leaves late-game hazards for later")
	tutorials.advance()
	await process_frame
	check(not paused and scene.rhythm.song_scheduled, "Dismissing the effect lesson schedules a fresh synced window")
	tutorials.enabled = false
	scene.restart()
	scene.queue_free()
	await create_timer(.25).timeout
	print("Rhythm statuses: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
