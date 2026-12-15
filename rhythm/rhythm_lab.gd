extends Control
const Shell = preload("res://global/game_shell.gd")
@onready var shell: Shell = get_node("/root/GameShell")
## Standalone host. Instantiate this scene later, call start_performance(), and
## consume performance_finished. Escape opens the global pause menu.
signal performance_finished(result: Dictionary)

const HIT_SOUNDS = preload("res://rhythm/hit_sounds.tres")
const Charts = preload("res://rhythm/practice_charts.gd")
const Session = preload("res://rhythm/rhythm_session.gd")
const StrumVisuals = preload("res://rhythm/strum_visuals.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const CircleInput = preload("res://rhythm/circle_input.gd")
const CombatMaps = preload("res://combat/combat_beatmaps.gd")
const Style = preload("res://rhythm/rhythm_theme.gd")
const BACKGROUND = preload("res://assets/backgrounds/1280x720/forest_clearing.png")
const PIANO_KEYS := [KEY_D, KEY_F, KEY_J, KEY_K]
const GUITAR_KEYS := [KEY_S, KEY_D, KEY_F]
const LANE_COLORS := [Color("79d8d0"), Color("97b9ff"), Color("c6a0ed"), Color("f2c675")]
const INK := Style.INK
const MUTED := Style.MUTED
const HIT_Y := 630.0
const TOP_Y := 230.0
const TRAVEL := 2.35
const EMPTY_RUNWAY_SECONDS := 2.0

@onready var hit_feedback: Control = $HitFeedback
var session = Session.new()
var instrument := "piano"
var running := false
var paused := false
var held_mask := 0
var song_time := 0.0
var feedback := "Choose an instrument, then start a phrase."
var feedback_color := INK
var feedback_life := 0.0
var offset_ms := 0.0
var music: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var sounds: Array[AudioStream] = []
var font: Font
var start_button: Button
var pause_button: Button
var piano_button: Button
var guitar_button: Button
var timpani_button: Button
var timpani_variation := -1
var offset_control: SpinBox
var mute_button: CheckButton
var results: Dictionary = {}
var audio_ended_at := -1
var performance_end_time := 0.0
var preparation_left := 0.0
var mode_button: Button

func _fit_canvas() -> void:
	var available := get_viewport_rect().size
	var zoom := minf(available.x / size.x, available.y / size.y)
	scale = Vector2.ONE * zoom
	position = (available - size * zoom) * 0.5

# Build the practice controls, connect the scorer, and register with the shared pause menu.
func _ready() -> void:
	_fit_canvas()
	get_viewport().size_changed.connect(_fit_canvas)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	font = preload("res://ui/clear_font.tres")
	music = AudioStreamPlayer.new()
	add_child(music)
	music.finished.connect(func(): audio_ended_at = Time.get_ticks_usec())
	for i in range(8):
		var voice := AudioStreamPlayer.new()
		voice.volume_db = HIT_SOUNDS.volume_db
		add_child(voice)
		voices.append(voice)
	session.judged.connect(_on_judged)
	session.note_hit.connect(hit_feedback.hit)
	piano_button = _button("Lyra / Piano", Rect2(224, 114, 160, 44), func(): _select("piano"))
	guitar_button = _button("Rowan / Guitar", Rect2(52, 114, 160, 44), func(): _select("guitar"))
	timpani_button = _button("Maro / Drums", Rect2(396, 114, 160, 44), func(): _select("timpani"))
	mode_button = _button("Return to battle / " + shell.key_name("switch_mode"), Rect2(830, 24, 318, 44), _return_to_battle)
	_button("Rhythm guide", Rect2(646, 24, 170, 44), _open_guide)
	start_button = _button("Start phrase", Rect2(698, 114, 180, 44), func(): start_performance(instrument))
	pause_button = _button("Pause", Rect2(890, 114, 118, 44), _toggle_pause)
	_button("Reset", Rect2(1020, 114, 128, 44), _reset)
	offset_control = SpinBox.new()
	offset_control.position = Vector2(919, 740)
	offset_control.size = Vector2(108, 34)
	offset_control.min_value = -250
	offset_control.max_value = 250
	offset_control.step = 5
	offset_control.suffix = "ms"
	offset_control.tooltip_text = "Adjust only if hits consistently feel early or late. Positive values let you press later; negative values let you press earlier. Saved for battle too."
	offset_control.value_changed.connect(func(value: float):
		offset_ms = value
		get_tree().set_meta("rhythm_offset_ms", value))
	offset_control.value_changed.connect(func(_value: float): shell._save_settings())
	add_child(offset_control)
	offset_control.value = float(get_tree().get_meta("rhythm_offset_ms", 0.0))
	offset_control.get_line_edit().focus_mode = Control.FOCUS_NONE
	mute_button = CheckButton.new()
	mute_button.text = "Mute audio"
	mute_button.position = Vector2(1039, 742)
	mute_button.toggled.connect(_set_muted)
	add_child(mute_button)
	_select("piano")
	get_viewport().size_changed.connect(queue_redraw)
	shell.register_scene(self)

func _button(title: String, bounds: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.position = bounds.position
	button.size = bounds.size
	button.focus_mode = Control.FOCUS_ALL
	Style.button(button)
	button.add_theme_font_override("font", font)
	button.add_theme_stylebox_override("focus", Style.panel(Color(0, 0, 0, 0), Style.GOLD))
	button.pressed.connect(callback)
	add_child(button)
	return button

# Reset the previous attempt and load the selected instrument's chart and sounds.
func _select(mode: String) -> void:
	_reset()
	instrument = mode
	session.setup(instrument, Charts.make_chart(instrument))
	performance_end_time = Charts.phrase_end(instrument)
	sounds.assign(HIT_SOUNDS.samples)
	music.stream = HIT_SOUNDS.timing_stream
	piano_button.disabled = mode == "piano"
	guitar_button.disabled = mode == "guitar"
	timpani_button.disabled = mode == "timpani"
	for tab in [piano_button, guitar_button, timpani_button]:
		tab.add_theme_color_override("font_disabled_color", Style.GOLD)
		tab.add_theme_stylebox_override("disabled", Style.panel(Color("3b3d30"), Style.GOLD))
	queue_redraw()

# Start a practice attempt, optionally using a custom chart and matching backing track.
func start_performance(mode: String = "piano", chart: Array[Dictionary] = [], backing: AudioStream = null) -> void:
	_select(mode)
	if mode == "timpani" and chart.is_empty():
		var count := CombatMaps.count(mode)
		var next := randi_range(0, count - 1 if timpani_variation < 0 else count - 2)
		if timpani_variation >= 0 and next >= timpani_variation:
			next += 1
		timpani_variation = next
		session.setup(mode, Charts.make_chart(mode, next))
	if not chart.is_empty():
		session.setup(mode, chart)
		performance_end_time = 0.0
		for note in chart:
			performance_end_time = maxf(performance_end_time, float(note.time) + float(note.duration))
	if backing:
		music.stream = backing
	# A caller-supplied backing should not compete with the default practice BGM.
	$BackgroundMusic.stream_paused = backing != null
	results.clear()
	held_mask = 0
	song_time = -0.1
	running = true
	audio_ended_at = -1
	feedback = "Get ready."
	hit_feedback.reset(mode, true)
	hit_feedback.countdown_left = EMPTY_RUNWAY_SECONDS
	preparation_left = EMPTY_RUNWAY_SECONDS
	start_button.text = "Restart phrase"
	pause_button.disabled = false

# Stop sounds and clear progress so the next attempt begins with no leftover held notes.
func _reset() -> void:
	if music:
		music.stop()
		music.stream_paused = false
	for voice in voices:
		voice.stop()
		voice.stream_paused = false
	running = false
	paused = false
	preparation_left = 0.0
	$BackgroundMusic.stream_paused = false
	hit_feedback.reset(instrument, true)
	held_mask = 0
	song_time = 0.0
	results.clear()
	feedback = "Choose a character, then start a phrase. No HP or MP is spent."
	feedback_color = INK
	feedback_life = 0.0
	session.setup(instrument, Charts.make_chart(instrument))
	if start_button:
		start_button.text = "Start phrase"
		pause_button.text = "Pause"
		pause_button.disabled = true
	queue_redraw()

func _open_guide() -> void:
	shell.guide_topic = {"guitar": 1, "piano": 2, "timpani": 3}[instrument]
	shell.open_menu()
	shell._show_page("guide")

func _toggle_pause() -> void:
	shell.open_menu()

# Lower volume instead of stopping playback, so muting does not change rhythm timing.
func _set_muted(value: bool) -> void:
	$BackgroundMusic.volume_db = -80.0 if value else -19.0
	music.volume_db = -80.0 if value else 0.0
	for voice in voices:
		voice.volume_db = -80.0 if value else HIT_SOUNDS.volume_db

# Follow the audio the player hears, continuing time after a track ends if a custom chart needs longer.
func _clock() -> float:
	# Monotonic, speaker-aligned clock per Godot's audio synchronization guide.
	if audio_ended_at >= 0:
		return maxf(song_time, music.stream.get_length() + (Time.get_ticks_usec() - audio_ended_at) / 1000000.0)
	return maxf(song_time, music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())

# Leave an empty runway first, then advance scoring until the whole phrase has finished.
func _process(delta: float) -> void:
	if not paused:
		feedback_life = maxf(0.0, feedback_life - delta)
	hit_feedback.countdown_left = preparation_left
	if running and not paused:
		if preparation_left > 0:
			preparation_left = maxf(0, preparation_left - delta)
			hit_feedback.countdown_left = preparation_left
			if preparation_left == 0:
				music.play()
			queue_redraw()
			return
		song_time = _clock()
		session.advance(song_time - offset_ms / 1000.0, held_mask)
		if session.is_complete() and song_time >= performance_end_time:
			_finish()
	queue_redraw()

# Read remapped keys and mouse clicks, then pass valid performance inputs to the scorer.
func _input(event: InputEvent) -> void:
	if running and instrument == "timpani" and CircleInput.is_hit(event, shell) and not shell.is_open:
		var point := CircleInput.local_pointer(self, event)
		if Circles.PRACTICE_AREA.has_point(point):
			get_viewport().set_input_as_handled()
			click_circle(point)
		return
	if not event is InputEventKey or event.echo or shell.is_open or shell.is_pause_event(event):
		return
	if event.pressed and shell.matches(event, "switch_mode"):
		_return_to_battle()
		return
	if event.pressed and shell.matches(event, "replay"):
		start_performance(instrument)
		get_viewport().set_input_as_handled()
		return
	var lane: int = shell.lane(event, instrument)
	var lane_count := 4 if instrument == "piano" else 3
	var is_lane := lane >= 0 and lane < lane_count
	if is_lane:
		if event.pressed:
			held_mask |= 1 << lane
		else:
			held_mask &= ~(1 << lane)
	if event.pressed and shell.matches(event, "back"):
		_reset()
		return
	if not running or paused or preparation_left > 0:
		return
	if is_lane or (instrument == "guitar" and (shell.matches(event, "strum_down") or shell.matches(event, "strum_up"))):
		get_viewport().set_input_as_handled()
	var time := _clock() - offset_ms / 1000.0
	# Settle elapsed holds/misses before evaluating this input event.
	# On a key release, advance observes the updated held mask immediately.
	session.advance(time, held_mask)
	if not event.pressed:
		return
	# Count-in inputs are harmless practice, not score penalties.
	if time < 4.0 * Charts.beat_seconds(instrument) - Session.GOOD_WINDOW:
		return
	if instrument == "piano" and is_lane:
		if session.press(time, lane, held_mask):
			_play_note(lane)
	elif instrument == "guitar" and (shell.matches(event, "strum_down") or shell.matches(event, "strum_up")):
		if session.press(time, 0, held_mask, 1 if shell.matches(event, "strum_down") else -1):
			_play_note(0 if shell.matches(event, "strum_down") else 1)

func click_circle(point: Vector2) -> bool:
	if not running or instrument != "timpani" or paused or preparation_left > 0 or shell.is_open or not Circles.PRACTICE_AREA.has_point(point):
		return false
	var now := _clock() - offset_ms / 1000.0
	if now < 4.0 * Charts.BEAT - Session.GOOD_WINDOW:
		return false
	if session.click(now, point, Circles.PRACTICE_AREA, Circles.RADIUS):
		_play_note((session.perfect + session.good - 1) % 4)
		return true
	return false

# Let notes overlap on separate sound players; reuse the first player if all voices are busy.
func _play_note(lane: int) -> void:
	for voice in voices:
		if not voice.playing:
			voice.stream_paused = false
			voice.stream = sounds[lane]
			voice.play()
			return
	voices[0].stream = sounds[lane]
	voices[0].play()

func _on_judged(message: String, successful: bool) -> void:
	hit_feedback.judge(message, successful)
	feedback = message
	feedback_color = Color("83e2c3") if successful else Color("ff9b93")
	feedback_life = 0.65

# Stop the attempt and report the final score to anything listening for a practice result.
func _finish() -> void:
	running = false
	session.finished = true
	music.stop()
	$BackgroundMusic.stream_paused = false
	results = session.result()
	pause_button.disabled = true
	feedback = "Phrase complete. Replay, or try another character."
	feedback_color = INK
	performance_finished.emit(results)

func _text(value: String, position: Vector2, size_px: int = 20, color: Color = INK) -> void:
	draw_string(font, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

# Paint the practice screen and its current instrument using the fixed design layout.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("191a17"))
	draw_texture_rect(BACKGROUND, Rect2(0, -42, maxf(1200, size.x), maxf(800, size.y)), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.065, 0.065, 0.055, 0.91))
	draw_rect(Rect2(0, 0, size.x, 92), Color(0.065, 0.065, 0.055, 0.85))
	_text("THE REHEARSAL ROOM", Vector2(52, 30), 12, Style.GOLD)
	draw_string(preload("res://ui/display_font.tres"), Vector2(50, 73), "Rhythm Lab", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, INK)
	draw_line(Vector2(52, 91), Vector2(1148, 91), Style.GOLD, 1)
	_text("FREE PLAY", Vector2(578, 141), 12, MUTED)
	_text("MARO / CIRCLESTRIKE" if instrument == "timpani" else ("LYRA / CHORDFALL" if instrument == "piano" else "ROWAN / STRUMLINE"), Vector2(52, 184), 14, Style.GOLD)
	_text("%d BPM  /  %d NOTES  /  %.0f SEC" % [Charts.GUITAR_BPM if instrument == "guitar" else Charts.BPM, session.notes.size(), performance_end_time], Vector2(856, 183), 13, MUTED)
	if instrument == "timpani":
		_draw_timpani_lab()
		_draw_footer()
		return
	_text("Tap at the line. Hold long notes; play chords together." if instrument == "piano" else "Hold the lit fret keys. Strum in the arrow's direction at the white line.", Vector2(52, 213), 16, MUTED)
	var count := 4 if instrument == "piano" else 3
	var left := 290.0
	var width := 620.0
	var lane_width := width / count
	var required_mask := int(_current_guitar_chord().mask) if instrument == "guitar" else 0
	draw_style_box(_panel(), Rect2(276, TOP_Y, 676, 470))
	_draw_metrics()
	for lane in range(count):
		var x := left + lane * lane_width
		var pressed := (held_mask & (1 << lane)) != 0
		if instrument == "guitar":
			StrumVisuals.fret(self, Rect2(x + 3, TOP_Y + 4, lane_width - 6, HIT_Y - TOP_Y + 52), (required_mask & (1 << lane)) != 0, pressed)
		else:
			draw_rect(Rect2(x + 3, TOP_Y + 4, lane_width - 6, HIT_Y - TOP_Y + 52), Color("242821"))
		if instrument == "guitar":
			draw_line(Vector2(x + lane_width / 2, TOP_Y), Vector2(x + lane_width / 2, HIT_Y), Color("927752"), 2)
		if instrument == "piano":
			draw_rect(Rect2(x + 4, HIT_Y + 12, lane_width - 8, 42), LANE_COLORS[lane] if pressed else Color("dce3ed"))
		else:
			draw_circle(Vector2(x + lane_width / 2, HIT_Y + 33), 23, LANE_COLORS[lane] if pressed else Color("34445b"))
		_text(shell.key_name("%s_%d" % [instrument, lane + 1]), Vector2(x + lane_width / 2 - 12, HIT_Y + 41), 18, Color("101724") if pressed or instrument == "piano" else INK)
	if instrument == "piano":
		for boundary in range(1, count):
			draw_rect(Rect2(left + boundary * lane_width - 12, HIT_Y + 12, 24, 19), Color("101724"))
	# Beat grid travels with the notes; stronger lines indicate measure starts.
	for beat in range(29):
		var y := HIT_Y - (beat * Charts.beat_seconds(instrument) - song_time) / TRAVEL * (HIT_Y - TOP_Y)
		if y >= TOP_Y and y <= HIT_Y:
			draw_line(Vector2(left, y), Vector2(left + width, y), Color("46536a") if beat % 4 == 0 else Color("29374b"), 1)
	for note in session.notes:
		if preparation_left > 0:
			break
		if note.state == "done":
			continue
		var y: float = HIT_Y - (float(note.time) - song_time) / TRAVEL * (HIT_Y - TOP_Y)
		var tail_y: float = HIT_Y - (float(note.time) + float(note.duration) - song_time) / TRAVEL * (HIT_Y - TOP_Y)
		if y < TOP_Y or tail_y > HIT_Y + 30:
			continue
		if note.state == "holding":
			y = HIT_Y
		if instrument == "guitar":
			# Frets stay in one shape; only strum cues travel to the hit line.
			draw_line(Vector2(left + 35, y), Vector2(left + width - 35, y), Color("927752"), 2)
			draw_style_box(_note_style(StrumVisuals.direction_color(int(note.direction))), Rect2(left + width / 2 - 56, y - 15, 112, 30))
			StrumVisuals.arrow(self, Vector2(left + width / 2 - 37, y), int(note.direction), 24, Color("101724"))
			_text("DOWN" if int(note.direction) == 1 else "UP", Vector2(left + width / 2 - 22, y + 7), 20, Color("101724"))
			continue
		for lane in range(count):
			if not (int(note.mask) & (1 << lane)):
				continue
			var x := left + lane_width * (lane + 0.5)
			if note.duration > 0.0:
				draw_line(Vector2(x, maxf(TOP_Y, tail_y)), Vector2(x, minf(y, HIT_Y)), Color(LANE_COLORS[lane], 0.5), 16)
			draw_style_box(_note_style(LANE_COLORS[lane]), Rect2(x - 45, y - 10, 90, 20))
	if not running and results.is_empty():
		draw_string(preload("res://ui/display_font.tres"), Vector2(left, 422), "Ready when you are", HORIZONTAL_ALIGNMENT_CENTER, width, 26, INK)
		draw_string(font, Vector2(left, 454), "Start a phrase to begin.", HORIZONTAL_ALIGNMENT_CENTER, width, 15, MUTED)
	draw_line(Vector2(left - 12, HIT_Y), Vector2(left + width + 12, HIT_Y), INK, 3)
	_text("HIT", Vector2(916, HIT_Y - 12), 12, MUTED)
	if instrument == "guitar":
		_draw_guitar_chord(left, lane_width)
		_text("STRUM PATTERN", Vector2(988, 365), 14, MUTED)
		StrumVisuals.pattern(self, Vector2(997, 388), 26, 22)
		StrumVisuals.arrow(self, Vector2(984, 430), 1, 18, StrumVisuals.direction_color(1))
		_text("= " + shell.key_name("strum_down"), Vector2(1000, 435), 14, MUTED)
		StrumVisuals.arrow(self, Vector2(984, 455), -1, 18, StrumVisuals.direction_color(-1))
		_text("= " + shell.key_name("strum_up"), Vector2(1000, 460), 14, MUTED)
	_draw_footer()

func _draw_metrics() -> void:
	draw_style_box(_panel(), Rect2(52, TOP_Y, 208, 470))
	draw_style_box(_panel(), Rect2(968, TOP_Y, 180, 470))
	_text("COMBO", Vector2(76, 263), 12, MUTED)
	_text(str(session.combo), Vector2(76, 304), 32, Style.GOLD)
	draw_line(Vector2(76, 325), Vector2(236, 325), Color("484837"))
	_text("ACCURACY", Vector2(76, 355), 12, MUTED)
	_text("%.1f%%" % (session.accuracy() * 100), Vector2(76, 392), 26)
	_text("PROGRESS", Vector2(988, 263), 12, MUTED)
	_text("%d / %d" % [session.perfect + session.good + session.missed, session.notes.size()], Vector2(988, 298), 24)
	_text("notes judged", Vector2(988, 322), 13, MUTED)
	if instrument != "guitar":
		_text("YOUR KEYS", Vector2(76, 470), 12, MUTED)
		_text(" / ".join(shell.lane_names("piano")) if instrument == "piano" else "Click or " + shell.key_name("circle_1") + " / " + shell.key_name("circle_2"), Vector2(76, 502), 18, Style.GOLD)
		_text("Hold notes with tails." if instrument == "piano" else "Gold = next circle", Vector2(76, 534), 14, MUTED)
	_text("PERFECT", Vector2(988, 533), 12, MUTED)
	_text(str(session.perfect), Vector2(988, 560), 21, Style.GOLD)
	_text("GOOD / MISS", Vector2(988, 600), 12, MUTED)
	_text("%d / %d" % [session.good, session.missed], Vector2(988, 628), 21)

func _draw_timpani_lab() -> void:
	_text("Aim at the next circle. Hit when the shrinking ring meets its edge.", Vector2(52, 213), 16, MUTED)
	draw_style_box(_panel(), Rect2(276, TOP_Y, 676, 470))
	_draw_metrics()
	if running and preparation_left <= 0:
		Circles.draw(self, session.notes, song_time, Circles.PRACTICE_AREA, font)
	elif results.is_empty() and not running:
		draw_arc(Vector2(614, 420), 44, 0, TAU, 64, Style.GOLD, 2, true)
		draw_arc(Vector2(614, 420), 68, 0, TAU, 64, Color("9ba982"), 2, true)
		_text("1", Vector2(608, 427), 22)
		_text("Ready when you are", Vector2(530, 530), 19, Style.INK)
		_text("Start a phrase to begin.", Vector2(530, 560), 15, MUTED)

func _draw_footer() -> void:
	var progress := clampf(song_time / maxf(performance_end_time, 0.01), 0, 1)
	draw_rect(Rect2(52, 711, 1096, 3), Color("484837"))
	draw_rect(Rect2(52, 711, 1096 * progress, 3), Style.GOLD)
	if not results.is_empty():
		draw_style_box(Style.panel(Color("191a17"), Style.GOLD), Rect2(330, 330, 570, 226))
		_text("PHRASE COMPLETE", Vector2(356, 365), 13, Style.GOLD)
		draw_string(preload("res://ui/display_font.tres"), Vector2(356, 413), "%.1f%% accuracy" % (results.accuracy * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK)
		_text("Best combo: %d" % results.max_combo, Vector2(356, 446), 18)
		_text("Perfect: %d   /   Good: %d   /   Missed: %d" % [results.perfect, results.good, results.missed], Vector2(356, 478), 16, MUTED)
		_text("Broken holds: %d   /   Stray inputs: %d" % [results.broken_holds, results.stray_inputs], Vector2(356, 506), 14, MUTED)
		_text("Press %s to replay, or choose another character." % shell.key_name("replay"), Vector2(356, 536), 14, Style.GOLD)
	if not running or feedback_life <= 0:
		_text(feedback, Vector2(52, 747), 14, feedback_color)
	_text("Esc: pause   /   %s: reset   /   %s: replay" % [shell.key_name("back"), shell.key_name("replay")], Vector2(52, 777), 13, MUTED)
	_text("Timing offset:", Vector2(808, 762), 14, MUTED)

func _fret_text(mask: int) -> String:
	var names: PackedStringArray = []
	for lane in range(3):
		if mask & (1 << lane):
			names.append(shell.key_name("guitar_%d" % (lane + 1)))
	return " + ".join(names)

# Choose the chord for this time, showing the first shape early so the player can prepare.
func _current_guitar_chord() -> Dictionary:
	var chords: Array[Dictionary] = Charts.guitar_chords()
	for chord in chords:
		if song_time < float(chord.time) + float(chord.duration):
			return chord
	return chords.back()

# Show the current chord, the next shape, and the time remaining before switching.
func _draw_guitar_chord(left: float, lane_width: float) -> void:
	var chords: Array[Dictionary] = Charts.guitar_chords()
	var index := 0
	while index < chords.size() - 1 and song_time >= float(chords[index].time) + float(chords[index].duration):
		index += 1
	var chord: Dictionary = chords[index]
	var preparing := song_time < float(chord.time)
	_text("PREPARE CHORD" if preparing else "HOLD CHORD", Vector2(76, 452), 14, MUTED)
	_text(_fret_text(int(chord.mask)), Vector2(76, 487), 25, Color("f2c675"))
	var remaining: float = maxf(0, float(chord.time) + float(chord.duration) - song_time)
	if preparing:
		_text("Hold this shape", Vector2(76, 518), 17, MUTED)
	else:
		_text("%.1fs left" % remaining, Vector2(76, 518), 17, MUTED)
	if index + 1 < chords.size():
		_text("NEXT: " + _fret_text(int(chords[index + 1].mask)), Vector2(76, 573), 18)
	else:
		_text("FINAL CHORD", Vector2(76, 573), 16, MUTED)
	draw_rect(Rect2(76, 540, 160, 4), Color("34445b"))
	draw_rect(Rect2(76, 540, 160 * clampf(remaining / Charts.GUITAR_CHORD_SECONDS, 0, 1), 4), Color("f2c675"))
	for lane in range(3):
		if int(chord.mask) & (1 << lane):
			draw_arc(Vector2(left + lane_width * (lane + 0.5), HIT_Y + 33), 27, 0, TAU, 40, Color("f2c675"), 2)

func refresh_bindings() -> void:
	mode_button.text = "Return to battle / " + shell.key_name("switch_mode")
	queue_redraw()

func _return_to_battle() -> void:
	shell.return_from_rhythm_lab()

# Refresh held keys and exclude paused time from the clock used after a track has ended.
func sync_after_pause(duration_usec: int) -> void:
	held_mask = shell.held_mask(instrument)
	if audio_ended_at >= 0:
		audio_ended_at += duration_usec

# Practice saves remember the instrument, rather than resuming halfway through a phrase.
func make_save() -> Dictionary:
	return {"instrument": instrument, "summary": "Rhythm Lab · " + instrument.capitalize()}

static func valid_save(data: Dictionary) -> bool:
	return data.get("instrument") in ["piano", "guitar", "timpani"]

func restore_save(data: Dictionary) -> void:
	if valid_save(data):
		_select(data.instrument)

func _panel() -> StyleBoxFlat:
	return Style.panel(Color("20211c"))

func _note_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	return style
