extends SceneTree
## Check authored difficulty changes through the same windows and practice charts players use.
const Songs = [preload("res://combat/beatmaps/warden_song.tres"), preload("res://combat/beatmaps/witch_song.tres"), preload("res://combat/beatmaps/king_song.tres")]
const Maps = preload("res://combat/combat_beatmaps.gd")
const Practice = preload("res://rhythm/practice_charts.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Mapping = preload("res://rhythm/circle_mapping.gd")
const Session = preload("res://rhythm/rhythm_session.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func circle_checks(notes: Array[Dictionary], area: Rect2) -> void:
	var session := Session.new()
	session.setup("timpani", notes)
	for index in range(notes.size()):
		var note: Dictionary = notes[index]
		check(session.click(note.time, area.position + note.position * area.size, area), "Each circle is readable and scoreable in order")
		if index > 0:
			var previous: Dictionary = notes[index - 1]
			check(note.time - previous.time >= Mapping.MIN_INTERVAL_SECONDS - 0.00001, "The extra circles retain a fair minimum interval")
			check(((note.position - previous.position) * area.size).length() <= Mapping.MAX_JUMP_PIXELS + 0.00001, "More cursor travel still respects the jump limit")
	session.advance(notes.back().time + 0.3, 0)
	check(session.accuracy() == 1.0 and session.is_complete(), "Denser circles remain perfectly playable")
func run() -> void:
	root.get_node("Story").enabled = false
	for song in Songs:
		var counts := [0, 0, 0]
		for note in song.timpani.notes:
			for tier in range(3):
				if int(note.difficulty) <= tier and tier <= int(note.get("max_difficulty", 2)):
					counts[tier] += 1
		check(counts[0] == int(song.loop_beats), "Simple has four circles per bar across the entire song")
		check(counts[1] == int(song.loop_beats) * 5 / 4 and counts[2] == counts[1], "Higher circle tiers keep a controlled one-per-beat ceiling")
		var intervals := {}
		var same_up := false
		var same_down := false
		var advanced: Array = song.guitar.notes.filter(func(note): return int(note.difficulty) == 2)
		for index in range(1, advanced.size()):
			var note: Dictionary = advanced[index]
			var previous: Dictionary = advanced[index - 1]
			intervals[snappedf(note.beat - previous.beat, 0.01)] = true
			same_up = same_up or (note.direction == -1 and previous.direction == -1)
			same_down = same_down or (note.direction == 1 and previous.direction == 1)
		check(same_up and same_down, "Advanced guitar includes consecutive ups and consecutive downs")
		check(intervals.has(0.5) and intervals.has(1.0) and intervals.has(1.5), "Advanced has fast runs, quarter notes, and breathing gaps")
		for tier in ["simple", "standard", "advanced"]:
			for phase in [0.0, 7.25, song.loop_seconds() - 3.0]:
				var window: Dictionary = song.window("timpani", phase, 8 if tier == "advanced" else 4, tier)
				circle_checks(window.notes, Circles.COMBAT_AREA)
		# Advanced replaces lower-tier heads, allowing genuine rests without stacked strums.
		for phase in range(int(song.loop_beats)):
			var window: Dictionary = song.window("guitar", phase * song.seconds_per_beat(), 8, "advanced")
			var session := Session.new()
			session.setup("guitar", window.notes)
			for index in range(window.notes.size()):
				var note: Dictionary = window.notes[index]
				check(session.press(note.time, 0, note.mask, note.direction), "Advanced direction and rhythm can earn a perfect hit")
				if index > 0:
					check(note.time > window.notes[index - 1].time, "Exclusive tier heads never duplicate a strum")
			session.advance(window.end_seconds + 0.3, 0)
			check(session.accuracy() == 1.0, "Advanced windows are scoreable through rests and loop seams")
	for variation in range(6):
		var practice := Practice.make_chart("timpani", variation)
		check(practice.size() == 20, "Every practice variation now fills four bars with twenty circles")
		circle_checks(practice, Circles.PRACTICE_AREA)
		var hard := Maps.chart("guitar", 3, variation, "advanced")
		var intervals := {}
		var repeats := false
		for index in range(1, hard.size()):
			intervals[snappedf(hard[index].time - hard[index - 1].time, 0.001)] = true
			repeats = repeats or hard[index].direction == hard[index - 1].direction
		check(intervals.size() > 1 and repeats, "Standalone advanced guitar uses the same varied phrases")
	print("Mapping variation: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
