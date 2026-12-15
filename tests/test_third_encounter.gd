extends SceneTree
## Production third boss mechanics, every song phase/tier, and safe save restoration.
const Rules = preload("res://combat/battle_state.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Save = preload("res://combat/battle_save.gd")
const Song = preload("res://combat/beatmaps/king_song.tres")
const Session = preload("res://rhythm/rhythm_session.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Mapping = preload("res://rhythm/circle_mapping.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func king(round_number: int = 1) -> BattleState:
	var state := Rules.new()
	state.encounter_id = "king"
	state.reset()
	state.round_number = round_number
	state.turn_cursor = 3
	return state
func rules_checks() -> void:
	var state := king()
	check(state.enemy.max_hp > Enemy.witch.maximum_hp and Enemy.witch.maximum_hp > Enemy.encounter.maximum_hp, "Boss HP rises with each larger party")
	var earlier: Array = Enemy.encounter.rotation.map(func(move): return move.id) + Enemy.witch.rotation.map(func(move): return move.id)
	check(Enemy.king.rotation.all(func(move): return move.id not in earlier), "The king has a separate royal fire moveset")
	check(state.intent().target == 1, "Ember Tithe visibly targets the most MP")
	var event := state.apply_enemy()
	check(event.hits.size() == 1 and event.hits[0].drained == 4 and state.party[1].mp == 28, "Tithe drains MP only after dealing damage")
	state = king()
	state.party[1].shield = 100
	event = state.apply_enemy()
	check(event.hits[0].amount == 0 and event.hits[0].drained == 0, "A full shield blocks Tithe's drain")
	state = king(2)
	state.party[0].shield = 100
	event = state.apply_enemy()
	check(event.hits.size() == 3 and state.party[0].slow == 0 and state.party[1].slow == 3, "Royal chains slow only heroes who lose HP")
	state = king(3)
	event = state.apply_enemy()
	check(event.charging and state.enemy.charging and state.enemy.exposed == 0.25 and state.enemy.exposed_turns == 1, "Raising the pyre spends an action and leaves a full-round opening")
	check(state.intent().id == "royal_pyre" and state.intent().target == -1, "The charge announces an unavoidable next-response release")
	var exposed_damage := state.damage_for(0, state.action_for(0, "attack"), 0.65)
	state.enemy.exposed = 0.0
	check(exposed_damage > state.damage_for(0, state.action_for(0, "attack"), 0.65), "The charge opening rewards attacking as well as defending")
	state.enemy.exposed = 0.25
	state.turn_cursor = 0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Save.capture(state, [], [])))
	check(Save.is_valid(saved), "A charged king and three-person stage can be saved")
	var restored := Rules.new()
	Save.restore(restored, saved)
	check(restored.encounter_id == "king" and restored.enemy.charging and restored.intent().id == "royal_pyre", "Loading cannot lose the pending blast")
	state.apply_player(0, state.action_for(0, "shield"), -1, 0.65)
	state.round_number = 4
	state.turn_cursor = 3
	event = state.apply_enemy()
	check(event.hits.size() == 3 and event.hits[0].absorbed == 22 and not state.enemy.charging and state.enemy.exposed == 0.0, "Iron Chorus absorbs the release, which closes the opening and clears charge")
	check(state.intent().id != "royal_pyre", "The blast cannot repeat without a new charge")
	state = king()
	state.enemy.hp = 400
	check(Enemy.is_furious(state.enemy), "The final 30% makes the king more dangerous")
	event = state.apply_enemy()
	check(event.hits[0].amount == 38, "Low-HP Fury raises raw damage by 15%")
	state = king(3)
	state.enemy.hp = 10
	state.enemy.burn = 18
	state.enemy.burn_turns = 1
	event = state.apply_enemy()
	check(state.outcome == "victory" and not state.enemy.charging, "A lingering-damage kill prevents the charge")
func chart_checks() -> void:
	check(Song.bpm == 90.0 and Song.loop_beats == 192.0 and absf(Song.loop_seconds() - 128.0261) < 0.002, "Insidia has a full 192-beat / 90 BPM chart")
	for mode in ["guitar", "piano", "timpani"]:
		var chart: Resource = Song.get(mode)
		var original := str(chart.notes)
		check(chart.notes[0].beat == 0 and chart.notes.back().beat >= 191, mode + " covers the complete song")
		for tier in ["simple", "standard", "advanced"]:
			var variations := {}
			for step in range(388):
				var origin: float = step * Song.seconds_per_beat() * 0.5
				var window: Dictionary = Song.window(mode, origin, 8 if tier == "advanced" else 4, tier)
				var valid: bool = not window.notes.is_empty()
				var signature: Array = []
				for i in range(window.notes.size()):
					var note: Dictionary = window.notes[i]
					var cycle := floorf((note.song_time - Song.beat_offset_seconds + 0.00001) / Song.loop_seconds())
					var beat: float = (note.song_time - cycle * Song.loop_seconds() - Song.beat_offset_seconds) / Song.seconds_per_beat()
					valid = valid and absf(beat * 4 - roundf(beat * 4)) < 0.0001
					valid = valid and note.time >= window.lead_seconds - 0.00001 and note.time + note.duration < window.end_seconds
					signature.append([snappedf(note.time - window.lead_seconds, 0.01), note.mask, note.direction, note.position])
					if mode == "timpani" and i > 0:
						var previous: Dictionary = window.notes[i - 1]
						valid = valid and note.time - previous.time >= Mapping.MIN_INTERVAL_SECONDS - 0.00001
						valid = valid and ((note.position - previous.position) * Circles.COMBAT_AREA.size).length() <= Mapping.MAX_JUMP_PIXELS + 0.00001
				check(valid and scoreable(mode, window.notes, window.end_seconds + 0.3), "%s %s phase %d stays synced and perfectly scoreable" % [mode, tier, step])
				variations[str(signature)] = true
			check(variations.size() > 1, mode + " " + tier + " changes with music position")
		check(original == str(chart.notes), "Window selection never mutates the master chart")
func scoreable(mode: String, notes: Array[Dictionary], finish: float) -> bool:
	var session := Session.new()
	session.setup(mode, notes)
	var held := 0
	var ends := [0.0, 0.0, 0.0, 0.0]
	for note in notes:
		for lane in range(4):
			if ends[lane] < note.time:
				held &= ~(1 << lane)
		session.advance(note.time, held)
		if mode == "timpani":
			session.click(note.time, Circles.COMBAT_AREA.position + note.position * Circles.COMBAT_AREA.size, Circles.COMBAT_AREA)
		else:
			var lane := 0
			while mode == "piano" and (1 << lane) != int(note.mask):
				lane += 1
			held |= int(note.mask)
			ends[lane] = note.time + note.duration
			session.press(note.time, lane, int(note.mask) if mode == "guitar" else held, note.direction)
	# Keep held notes down until every tail has resolved.
	session.advance(finish, 15)
	return session.is_complete() and is_equal_approx(session.accuracy(), 1.0)

func run() -> void:
	root.get_node("Story").enabled = false
	rules_checks()
	chart_checks()
	root.get_node("Tutorials").enabled = false
	var scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "king"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(scene.audio.song == Song and scene.audio.music.stream is AudioStreamMP3 and scene.audio.music.stream.loop, "The live third encounter uses looping Insidia")
	check(scene.get_node("HUD/TurnOrder/Warden/Mask/Portrait").texture.atlas == scene.foe.sprite.texture, "The king's turn-order portrait matches his actor")
	scene.battle.round_number = 3
	for actor in range(3):
		scene.choose_action(0)
	check(await Helpers.finish_round(scene), "Raise the Pyre completes through the real action queue and presentation")
	check(scene.battle.enemy.charging and scene.battle.intent().id == "royal_pyre", "The live UI retains the announced release after charging")
	scene.choose_action(2)
	scene.choose_action(2)
	scene.choose_target(1)
	scene.choose_action(2)
	check(await Helpers.finish_round(scene), "The party can shield, heal, and rally before the live Royal Pyre")
	check(not scene.battle.enemy.charging and scene.history.any(func(line): return line.begins_with("Royal Pyre")), "The announced blast resolves through the shared spell presentation")
	var results: Array[Dictionary] = []
	scene.rhythm.completed.connect(func(value): results.append(value))
	scene.rhythm.start("timpani", "Insidia live window", 1, "", "advanced")
	var shell = root.get_node("GameShell")
	shell.open_menu()
	var frozen: float = scene.audio.song_time()
	await create_timer(0.2).timeout
	check(scene.audio.song_time() == frozen and scene.audio.music.stream_paused, "Pausing freezes Insidia and its selected window")
	shell.resume_game(false)
	await create_timer(2 + scene.rhythm.end_seconds + 0.4).timeout
	check(results.size() == 1 and results[0].missed == results[0].note_count and scene.audio.music.playing, "A live Insidia window finishes once from the music clock")
	scene.audio.music.seek(Song.loop_seconds() - 0.6)
	await create_timer(0.2).timeout
	var before_loop: float = scene.audio.song_time()
	await create_timer(0.7).timeout
	check(scene.audio._loops >= 1 and absf(scene.audio.song_time() - before_loop - 0.7) < 0.12, "The actual Insidia MP3 loop preserves the unwrapped clock")
	scene.queue_free()
	await Helpers.settle(self)
	# Let the audio mixer release stopped native playback before engine shutdown.
	await create_timer(0.25).timeout
	print("Third encounter: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
