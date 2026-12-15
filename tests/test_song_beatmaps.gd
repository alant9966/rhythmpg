extends SceneTree
## Full-song selection, scoreability, music phase, and actual native-loop/pause integration.
const Song = preload("res://combat/beatmaps/warden_song.tres")
const Session = preload("res://rhythm/rhythm_session.gd")
const Timing = preload("res://rhythm/rhythm_timing.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0

class TestClock extends Node:
	var song: Resource = preload("res://combat/beatmaps/warden_song.tres")
	var position := 0.0
	func song_time() -> float:
		return position

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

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
	Helpers.use_full_kits(self)
	check(absf(Song.loop_seconds() - 128.0 * 60.0 / Song.bpm) < 0.002, "Track length matches the 110 BPM / 128 beat grid")
	var pristine := str(Song.piano.notes)
	for mode in ["guitar", "piano", "timpani"]:
		var master: Resource = Song.get(mode)
		check(master.notes[0].beat == 0 and master.notes.back().beat >= 127, mode + " covers the entire song")
		for tier in ["simple", "standard", "advanced"]:
			var beats := 8 if tier == "advanced" else 4
			var signatures := {}
			# Every half-beat phase throughout the song, including windows across the seam.
			for phase in range(260):
				var origin: float = phase * Song.seconds_per_beat() * 0.5
				var selected: Dictionary = Song.window(mode, origin, beats, tier)
				var notes: Array[Dictionary] = selected.notes
				var signature: Array = []
				for note in notes:
					signature.append([snappedf(note.time - notes[0].time, 0.001), note.mask, note.direction, note.position])
				signatures[str(signature)] = true
				var valid: bool = not notes.is_empty() and selected.lead_seconds >= Timing.approach(mode) - 0.00001
				var previous := -INF
				for note in notes:
					var phase_seconds: float = fposmod(note.song_time, Song.loop_seconds())
					valid = valid and note.time >= previous and note.time >= selected.lead_seconds - 0.00001
					valid = valid and note.time + note.duration < selected.end_seconds
					valid = valid and absf(phase_seconds - Song.beat_offset_seconds - note.beat * Song.seconds_per_beat()) < 0.00001
					previous = note.time
				check(valid, "%s %s phase %d has ordered, aligned future notes and bounded holds" % [mode, tier, phase])
				check(scoreable(mode, notes, selected.end_seconds), "%s %s phase %d supports 100%% accuracy" % [mode, tier, phase])
				if mode == "timpani":
					var separate := true
					for i in range(notes.size()):
						for j in range(i + 1, notes.size()):
							if notes[j].time - notes[i].time <= Circles.APPROACH + Session.GOOD_WINDOW:
								separate = separate and ((notes[i].position - notes[j].position) * Circles.COMBAT_AREA.size).length() >= 2 * Circles.RADIUS + 6
					check(separate, "Circle windows keep simultaneously visible targets separate")
			check(signatures.size() > 1, "%s %s has different playable patterns throughout the song" % [mode, tier])
		var early: Dictionary = Song.window(mode, 0, 4, "standard")
		var later: Dictionary = Song.window(mode, 13.7, 4, "standard")
		check(str(early.notes) != str(later.notes), mode + " changes with song position")
		var repeated: Dictionary = Song.window(mode, 13.7 + Song.loop_seconds() * 3, 4, "standard")
		check(later.notes.size() == repeated.notes.size(), mode + " repeats the same source map on later loops")
		for i in range(later.notes.size()):
			check(is_equal_approx(later.notes[i].time, repeated.notes[i].time) and later.notes[i].mask == repeated.notes[i].mask, "Loop repetition preserves relative notes")
		for offset in [-0.25, 0.25]:
			check(Song.window(mode, 7.3, 4, "standard", 3, offset).lead_seconds >= Timing.approach(mode) + absf(offset) - 0.00001, "Calibration preserves the full reading window")
	check(str(Song.piano.notes) == pristine, "Window construction never mutates the master map")
	var custom: Resource = Song.duplicate()
	custom.piano = Song.piano.duplicate()
	var boundary_notes: Array[Dictionary] = [
		{"beat": 0.0, "mask": 1, "hold_beats": 5.0},
		{"beat": 2.0, "mask": 2, "hold_beats": 4.0},
		{"beat": 3.0, "mask": 4, "hold_beats": 4.0},
		{"beat": 6.0, "mask": 1, "hold_beats": 3.0}]
	custom.piano.notes = boundary_notes
	var bounded: Dictionary = custom.window("piano", 0, 4, "standard")
	check(bounded.notes.size() == 2 and bounded.notes[0].beat == 3, "Holds with onsets before the slice are omitted")
	for note in bounded.notes:
		check(note.time + note.duration < bounded.end_seconds, "Holds crossing the slice boundary are shortened")
	# Exercise the real overlay against a deterministic music transport.
	var clock := TestClock.new()
	root.add_child(clock)
	var rhythm = load("res://scenes/components/combat_rhythm.tscn").instantiate()
	rhythm.song_clock = clock
	root.add_child(rhythm)
	rhythm.set_process(false)
	for mode in ["guitar", "piano", "timpani"]:
		clock.position = 21.37
		rhythm.gameplay_revealed = false
		rhythm.start(mode, "Song test", 6, "", "advanced")
		clock.position += 0.83
		rhythm._process(0.83)
		check(not rhythm.song_scheduled, "Camera transition waits to capture song phase")
		rhythm.reveal_gameplay()
		check(is_equal_approx(rhythm.song_origin, clock.position + 2.0), "Reveal captures the current BGM position")
		var countdown: Array[String] = []
		for tick in range(4):
			rhythm._process(0)
			countdown.append(rhythm.hit_feedback.countdown_text())
			clock.position += 0.5
		check(countdown == ["3", "2", "1", "Start!"], "Countdown follows the BGM clock")
		rhythm._process(0)
		check(rhythm.preparation_left == 0 and not rhythm.audio.player.playing and rhythm.audio.player.stream == null, "Combat uses no second music or silent timing stream")
		clock.position += 0.3
		rhythm._process(0)
		check(absf(rhythm.time - 0.3) < 0.00001, "Visuals advance from absolute BGM time")
		check(rhythm.session.notes.all(func(note): return note.mask == 6) if mode == "guitar" else true, "Guitar retains the selected skill's frets")
		rhythm.resolve_now()
		check(not rhythm.active and clock.position > 0, "Forfeit leaves song transport intact")
	rhythm.queue_free()
	clock.queue_free()
	# Real native looping and global pause, using a short WAV to exercise several wraps.
	var scene = load("res://scenes/combat.tscn").instantiate()
	var audio = scene.get_node("Audio")
	var short_stream := AudioStreamWAV.new()
	short_stream.format = AudioStreamWAV.FORMAT_16_BITS
	short_stream.mix_rate = 8000
	var silence := PackedByteArray()
	silence.resize(16000)
	short_stream.data = silence
	var short_song: Resource = Song.duplicate()
	short_song.stream = short_stream
	root.add_child(scene)
	audio.configure_song(short_song)
	current_scene = scene
	await Helpers.settle(self)
	await create_timer(0.25).timeout
	var before: float = audio.song_time()
	await create_timer(2.1).timeout
	var after: float = audio.song_time()
	check(absf(after - before - 2.1) < 0.12 and audio._loops >= 2, "Audible clock advances smoothly across two native loops")
	var shell = root.get_node("GameShell")
	shell.open_menu()
	var frozen: float = audio.song_time()
	await create_timer(0.2).timeout
	check(audio.song_time() == frozen and audio.music.stream_paused, "Global pause freezes the shared song clock")
	shell.resume_game(false)
	await create_timer(0.3).timeout
	check(absf(audio.song_time() - frozen - 0.3) < 0.12, "Resume continues the song clock without counting paused time")
	scene.queue_free()
	await Helpers.settle(self)
	# Real Warden music must finish performances through the live clock without input.
	scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var results: Array[Dictionary] = []
	scene.rhythm.completed.connect(func(result): results.append(result))
	for mode in ["guitar", "piano", "timpani"]:
		scene.rhythm.start(mode, "Live completion", 3, "", "standard")
		var count: int = scene.rhythm.session.notes.size()
		var duration: float = scene.rhythm.EMPTY_RUNWAY_SECONDS + scene.rhythm.end_seconds + 0.4
		await create_timer(duration).timeout
		check(not scene.rhythm.active and results.back().note_count == count and results.back().missed == count and results.back().accuracy == 0, mode + " completes once from live BGM and scores all misses")
		check(scene.audio.music.playing and scene.audio.music.pitch_scale == 1.0, mode + " completion preserves music playback")
	check(results.size() == 3, "Each live performance emits exactly one result")
	scene.queue_free()
	await Helpers.settle(self)
	# Let the audio mixer release stopped native playback before engine shutdown.
	await create_timer(0.25).timeout
	print("Song beatmaps: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
