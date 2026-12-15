extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
## Check difficulty selection, every generated map, and the live audio/session connection.
const Difficulty = preload("res://combat/skill_rhythm.gd")
const Maps = preload("res://combat/combat_beatmaps.gd")
const Session = preload("res://rhythm/rhythm_session.gd")
const State = preload("res://combat/battle_state.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

# Play a chart chronologically, releasing sustains at their actual ends.
func play_perfect(mode: String, notes: Array[Dictionary], end: float) -> bool:
	var session := Session.new()
	session.setup(mode, notes)
	var events: Array[Dictionary] = []
	for note in notes:
		events.append({"time": note.time, "release": false, "note": note})
		if note.duration > 0:
			events.append({"time": note.time + note.duration, "release": true, "note": note})
	events.sort_custom(func(a, b): return a.time < b.time)
	var held := 0
	for event in events:
		var note: Dictionary = event.note
		session.advance(event.time, held)
		if event.release:
			held &= ~int(note.mask)
		elif mode == "timpani":
			session.click(event.time, Circles.COMBAT_AREA.position + note.position * Circles.COMBAT_AREA.size, Circles.COMBAT_AREA)
		else:
			var lane := 0
			while mode == "piano" and (1 << lane) != note.mask:
				lane += 1
			if note.duration > 0:
				held |= int(note.mask)
			session.press(event.time, lane, int(note.mask) if mode == "guitar" else held, note.direction)
	session.advance(end, held)
	return session.is_complete() and session.accuracy() == 1.0 and session.broken_holds == 0

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	var state := State.new()
	var expected := [["simple", "advanced", "standard", "simple"], ["simple", "advanced", "standard", "simple"], ["simple", "advanced", "advanced", "simple"]]
	for actor in range(3):
		for index in range(6):
			var action: Dictionary = state.actions(actor)[index]
			var profile := Difficulty.for_action(action)
			check(profile == null if index >= 4 else profile.key == expected[actor][index], "%s has the intended tier or skips rhythm" % action.name)
	check(Difficulty.for_action({"id": "new", "cost": 4}).key == "standard", "New mid-cost skills use standard maps")
	check(Difficulty.for_action({"id": "new", "cost": 8}).key == "advanced", "New expensive skills use advanced maps")
	check(Difficulty.for_action({"id": "new", "power": 40}).key == "advanced", "High power can raise difficulty independently of MP")
	for mode in ["guitar", "piano", "timpani"]:
		var previous_max := 0
		for tier in ["simple", "standard", "advanced"]:
			var profile := Difficulty.for_tier(tier)
			var largest := 0
			var signatures: Array[String] = []
			for variation in range(Maps.count(mode)):
				var notes := Maps.chart(mode, 3, variation, tier)
				signatures.append(str(notes))
				var last := -1.0
				var valid := true
				for note in notes:
					valid = valid and note.time >= last and note.time >= Difficulty.lead_seconds(profile)
					valid = valid and note.time + note.duration < Difficulty.end_seconds(profile)
					if mode == "guitar":
						var beat: float = (note.time - Difficulty.lead_seconds(profile)) * profile.bpm / 60.0
						valid = valid and note.mask == 3 and note.direction in [-1, 1]
						if tier != "advanced":
							valid = valid and note.direction == (1 if is_equal_approx(beat, roundf(beat)) else -1)
					elif mode == "timpani":
						valid = valid and Rect2(0, 0, 1, 1).has_point(note.position)
					last = note.time
				var label := "%s / %s / %d" % [mode, tier, variation]
				check(valid, label + " has valid ordered notes, holds, directions and positions")
				check(notes.size() > previous_max, label + " has more notes than every lower-tier variation")
				check(play_perfect(mode, notes, Difficulty.end_seconds(profile)), label + " supports a chronological perfect score")
				var missed := Session.new()
				missed.setup(mode, notes)
				missed.advance(Difficulty.end_seconds(profile), 0)
				check(missed.is_complete() and missed.accuracy() == 0, label + " resolves to zero with no input")
				largest = maxi(largest, notes.size())
			check(signatures.all(func(value): return signatures.count(value) == 1), "%s / %s has six distinct maps" % [mode, tier])
			previous_max = largest
	var rhythm = load("res://scenes/components/combat_rhythm.tscn").instantiate()
	root.add_child(rhythm)
	await process_frame
	for tier in ["simple", "standard", "advanced"]:
		var seen: Array[int] = []
		for index in range(6):
			seen.append(rhythm._next_variation("guitar", tier))
		check(seen.size() == 6 and seen.all(func(value): return seen.count(value) == 1), tier + " has an independent six-map shuffle bag")
		check(rhythm._next_variation("guitar", tier) != seen.back(), tier + " avoids a repeat at the shuffle boundary")
	# Real audio must continue counting elapsed seconds at every playback speed.
	for actor in range(3):
		for index in [0, 1, 2, 3]:
			var action: Dictionary = state.actions(actor)[index]
			rhythm.start_action(state.party[actor].instrument, action)
			var profile := Difficulty.for_action(action)
			check(rhythm.profile == profile and is_equal_approx(rhythm.end_seconds, Difficulty.end_seconds(profile)), action.name + " starts the selected live profile")
			check(is_equal_approx(rhythm.audio.player.pitch_scale, Difficulty.tempo_scale(profile)) and rhythm.audio.voices.all(func(voice): return is_equal_approx(voice.pitch_scale, 1.0)), action.name + " changes only the silent clock speed, preserving percussion timbre")
			check(rhythm.audio.player.stream.get_length() > (rhythm.end_seconds + 0.25) * Difficulty.tempo_scale(profile), action.name + " audio lasts beyond the final judgement")
	for tier in ["simple", "standard", "advanced"]:
		rhythm.start("piano", "Clock test", 3, "", tier)
		rhythm.set_process(false)
		rhythm.audio.play_backing()
		await create_timer(0.55).timeout
		var start: float = rhythm._clock()
		await create_timer(0.30).timeout
		var elapsed: float = rhythm._clock() - start
		check(absf(elapsed - 0.30) < 0.08, "%s audio clock measures real seconds: %.3f" % [tier, elapsed])
		rhythm.cancel()
	# Even if every note has been judged, the host must wait for this tier's end.
	var results: Array[Dictionary] = []
	rhythm.completed.connect(func(result): results.append(result))
	for tier in ["simple", "standard", "advanced"]:
		rhythm.start("piano", "Completion test", 3, "", tier)
		rhythm.preparation_left = 0
		rhythm.session.advance(rhythm.end_seconds, 0)
		rhythm.time = rhythm.end_seconds - 0.01
		rhythm._process(0)
		check(rhythm.active, tier + " does not finish before its own phrase end")
		var before := results.size()
		rhythm.time = rhythm.end_seconds
		rhythm._process(0)
		rhythm._process(0)
		check(not rhythm.active and results.size() == before + 1 and results.back().accuracy == 0, tier + " finishes once at its own phrase end")
	rhythm.queue_free()
	await create_timer(0.2).timeout
	print("Skill rhythm: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
