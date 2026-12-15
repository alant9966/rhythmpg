extends Control
const Shell = preload("res://global/game_shell.gd")
@onready var shell: Shell = get_node("/root/GameShell")
## Rhythm input and scoring use BattleAudio's song clock; RhythmAudio owns hit voices.
signal completed(result: Dictionary)
signal note_hit(note: Dictionary)
@export_range(0.0, 1.0, 0.01) var dim_opacity := 0.78
## Assigned by combat.tscn; standalone overlays retain their independent test/practice clock.
@export var song_clock: Node
const Session = preload("res://rhythm/rhythm_session.gd")
const Beatmaps = preload("res://combat/combat_beatmaps.gd")
const RhythmView = preload("res://combat/combat_rhythm_view.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const CircleInput = preload("res://rhythm/circle_input.gd")
const Difficulty = preload("res://combat/skill_rhythm.gd")
const BEAT := Beatmaps.BEAT
const LEAD := Beatmaps.LEAD
const END := LEAD + 4 * BEAT
const EMPTY_RUNWAY_SECONDS := 2.0
var effect_profile: Dictionary = {}
var joint_chart := false
var preparation_seconds := 2.0
var profile: Resource
var lead_seconds := LEAD
var end_seconds := END
var gameplay_revealed := true
var presentation_weight := 1.0
var presentation_outro := false
var session = Session.new()
var instrument := "guitar"
var active := false
var paused := false
var time := -0.1
var held := 0
var chord_mask := 3
var feedback := "READY"
@onready var audio: Node = $RhythmAudio
@onready var hit_feedback: Control = $HitFeedback
var font: Font
var offset_ms := 0.0
var title := ""
var preparation_left := 0.0
var variation_index := 0
var pattern_name := ""
var pattern_directions: Array = []
var bonus_hint := ""
var rng := RandomNumberGenerator.new()
var variation_bags: Dictionary = {}
var last_variation: Dictionary = {}
var song_origin := 0.0
var song_scheduled := false
var before_reveal: Callable
var _session_generation := 0
var tutorial_pending := false

func travel_seconds(mode: String = "") -> float:
	return preload("res://rhythm/rhythm_timing.gd").approach(instrument if mode.is_empty() else mode) * float(effect_profile.get("travel", 1.0))

func note_color(color: Color, remaining: float) -> Color:
	return Color(color, color.a * (0.35 if effect_profile.get("fogged", false) and remaining > 0.45 else 1.0))

func _ready() -> void:
	font = preload("res://ui/clear_font.tres")
	rng.randomize()
	session.judged.connect(func(message: String, success: bool):
		feedback = message
		hit_feedback.judge(message, success))
	session.note_hit.connect(func(note: Dictionary):
		hit_feedback.hit(note)
		note_hit.emit(note))
	hide()

static func chart(mode: String, mask: int = 3, variation: int = 0, tier: String = "standard") -> Array[Dictionary]:
	return Beatmaps.chart(mode, mask, variation, tier)

# Shuffle all patterns into a bag. Use each once before reshuffling, without an immediate repeat.
func _next_variation(mode: String, tier: String = "standard") -> int:
	var key := "%s:%s" % [mode, tier]
	var bag: Array = variation_bags.get(key, [])
	if bag.is_empty():
		bag = range(Beatmaps.count(mode))
		for i in range(bag.size() - 1, 0, -1):
			var other := rng.randi_range(0, i)
			var value: int = bag[i]
			bag[i] = bag[other]
			bag[other] = value
		if bag.back() == last_variation.get(key, -1):
			var value: int = bag[0]
			bag[0] = bag.back()
			bag[bag.size() - 1] = value
	var selected: int = bag.pop_back()
	variation_bags[key] = bag
	last_variation[key] = selected
	return selected

func start_action(mode: String, action: Dictionary) -> void:
	var selected := Difficulty.for_action(action)
	if selected == null:
		return
	# Bits represent fret lanes, independent of the player's chosen keybindings.
	var frets := 0b101
	match str(action.id):
		"attack": frets = 0b011
		"rend": frets = 0b110
	start(mode, str(action.name), frets, str(action.get("perfect", "")), selected.key)

# Clear the last performance and prepare fresh notes, sounds, and an empty runway for this action.
func start(mode: String, action_name: String, mask: int = 3, perfect_bonus: String = "", tier: String = "standard", joint: bool = false, preparation: float = 2.0) -> void:
	cancel()
	offset_ms = float(get_tree().get_meta("rhythm_offset_ms", 0.0))
	instrument = mode
	joint_chart = joint
	preparation_seconds = preparation
	chord_mask = mask
	title = action_name
	bonus_hint = perfect_bonus
	profile = Difficulty.for_tier(tier)
	if joint:
		profile = profile.duplicate()
		profile.beats = 4
	lead_seconds = Difficulty.lead_seconds(profile)
	end_seconds = Difficulty.end_seconds(profile)
	variation_index = _next_variation(mode, tier) if song_clock == null else 0
	pattern_name = Beatmaps.pattern_name(mode, variation_index, tier)
	pattern_directions.clear()
	var notes: Array[Dictionary] = []
	if song_clock == null:
		notes = chart(mode, mask, variation_index, tier)
		if mode == "timpani":
			notes = preload("res://rhythm/circle_mapping.gd").relax(notes, Circles.COMBAT_AREA, travel_seconds(mode))
	if mode == "guitar":
		for note in notes:
			pattern_directions.append(note.direction)
	hit_feedback.reset(mode)
	hit_feedback.hide()
	session.setup(mode, notes)
	held = 0
	time = -0.1
	paused = false
	feedback = "READY"
	audio.load_instrument(mode, Difficulty.tempo_scale(profile) if song_clock == null else 1.0, song_clock == null)
	if song_clock != null and song_clock.has_method("set_rhythm_muffle"):
		song_clock.set_rhythm_muffle(effect_profile.get("muffled", false))
		for voice in audio.voices:
			voice.bus = song_clock.status_bus
	preparation_left = preparation_seconds
	song_scheduled = false
	active = true
	if song_clock != null and gameplay_revealed:
		_schedule_song_window()
	show()
	queue_redraw()

# Stop playback and hide this performance without sending a completed score.
func cancel() -> void:
	_session_generation += 1
	tutorial_pending = false
	presentation_outro = false
	active = false
	paused = false
	preparation_left = 0.0
	audio.stop()
	if is_instance_valid(song_clock) and song_clock.has_method("set_rhythm_muffle"):
		song_clock.set_rhythm_muffle(false)
	for voice in audio.voices:
		voice.bus = &"Master"
	hit_feedback.reset(instrument)
	hit_feedback.hide()
	hide()

# The camera transition calls this only after the battle menu has fully faded away.
func reveal_gameplay() -> void:
	var generation := _session_generation
	gameplay_revealed = true
	tutorial_pending = true
	queue_redraw()
	if active and before_reveal.is_valid():
		await before_reveal.call(instrument)
	if generation != _session_generation or not is_inside_tree():
		return
	tutorial_pending = false
	hit_feedback.show()
	if active and song_clock != null and not song_scheduled:
		_schedule_song_window()
	elif active and song_clock == null and preparation_left <= 0 and not audio.player.playing:
		audio.play_backing()
	queue_redraw()

## Capture the music phase after the camera reveal. The BGM continues through preparation.
func _schedule_song_window() -> void:
	preparation_left = preparation_seconds
	song_origin = song_clock.song_time() + preparation_seconds
	var selected: Dictionary = song_clock.song.window(instrument, song_origin, profile.beats, profile.key, chord_mask, offset_ms / 1000.0, travel_seconds(), joint_chart)
	lead_seconds = selected.lead_seconds
	end_seconds = selected.end_seconds
	pattern_name = "%s — song beat %.1f / %.1f BPM" % [profile.title,
		fposmod(selected.first_song_time, song_clock.song.loop_seconds()) / song_clock.song.seconds_per_beat(), song_clock.song.bpm]
	session.setup(instrument, selected.notes)
	pattern_directions.clear()
	for note in selected.notes:
		if instrument == "guitar":
			pattern_directions.append(note.direction)
	time = -preparation_seconds
	song_scheduled = true

func gameplay_visible() -> bool:
	return active and gameplay_revealed and not presentation_outro

# Keep the dark overlay visible during the return transition, with the actual rhythm notes hidden.
func begin_outro() -> void:
	presentation_outro = true
	hit_feedback.hide()
	show()
	queue_redraw()

func end_outro() -> void:
	gameplay_revealed = true
	presentation_outro = false
	presentation_weight = 1.0
	hide()
	queue_redraw()

func dimmer_rect() -> Rect2:
	# The fitted combat canvas may be centered inside a wider viewport.
	# Cover the entire viewport, including negative local/letterbox coordinates.
	return (get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(2.0)

# Forfeiting ends the challenge immediately with zero accuracy, so the skill has no effect.
func resolve_now() -> void:
	if not active:
		return
	var result: Dictionary = session.result()
	result.accuracy = 0.0
	cancel()
	completed.emit(result)

func _clock() -> float:
	if song_clock != null:
		return maxf(time, song_clock.song_time() - song_origin)
	return audio.clock(time)

# Wait for preparation and the camera reveal, then judge notes against the audio clock.
func _process(delta: float) -> void:
	if presentation_outro:
		queue_redraw()
		return
	if not active or paused or tutorial_pending:
		return
	if not gameplay_revealed:
		# The visible countdown starts only after the camera/HUD transition.
		hit_feedback.hide()
		queue_redraw()
		return
	hit_feedback.show()
	if preparation_left > 0:
		preparation_left = maxf(0, song_origin - song_clock.song_time()) if song_clock != null else maxf(0, preparation_left - delta)
		hit_feedback.countdown_left = preparation_left
		if preparation_left == 0 and song_clock == null:
			audio.play_backing()
		queue_redraw()
		return
	hit_feedback.countdown_left = 0.0
	time = _clock()
	# The calibration setting is in milliseconds; the scorer expects seconds.
	session.advance(time - offset_ms / 1000.0, held)
	if time >= end_seconds + maxf(0, offset_ms / 1000.0) and session.is_complete():
		var result: Dictionary = session.result()
		cancel()
		completed.emit(result)
	queue_redraw()

func toggle_pause() -> void:
	shell.open_menu()

# Translate keys or clicks into instrument input while leaving the global pause key to GameShell.
func _input(event: InputEvent) -> void:
	if active and instrument == "timpani" and CircleInput.is_hit(event, shell) and not shell.is_open:
		get_viewport().set_input_as_handled()
		if preparation_left <= 0 and not paused:
			var point := Circles.logical_point(CircleInput.local_pointer(self, event), size)
			click_circle(point)
		return
	if not active or not event is InputEventKey or event.echo or shell.is_open or shell.is_pause_event(event):
		return
	var lane: int = shell.lane(event, instrument)
	if lane >= 0:
		if event.pressed:
			# Turn on this lane's bit when pressed; turn it off when released.
			held |= 1 << lane
		else:
			held &= ~(1 << lane)
	get_viewport().set_input_as_handled()
	if event.pressed and shell.matches(event, "back"):
		resolve_now()
		return
	if not gameplay_revealed or paused or tutorial_pending or preparation_left > 0:
		return
	var now := _clock() - offset_ms / 1000.0
	session.advance(now, held)
	if not event.pressed or now < lead_seconds - Session.GOOD_WINDOW:
		return
	if instrument == "piano" and lane >= 0:
		if session.press(now, lane, held):
			_sound(lane)
	elif instrument == "guitar" and (shell.matches(event, "strum_up") or shell.matches(event, "strum_down")):
		# Down strums use +1 and up strums use -1.
		if session.press(now, 0, held, 1 if shell.matches(event, "strum_down") else -1):
			_sound(0 if shell.matches(event, "strum_down") else 1)

# Only judge clicks inside the timpani play area after preparation has finished.
func click_circle(point: Vector2) -> bool:
	if not gameplay_revealed or not active or instrument != "timpani" or preparation_left > 0 or paused or tutorial_pending or shell.is_open or not Circles.COMBAT_AREA.has_point(point):
		return false
	var now := _clock() - offset_ms / 1000.0
	if now < lead_seconds - Session.GOOD_WINDOW:
		return false
	if session.click(now, point, Circles.COMBAT_AREA, Circles.RADIUS):
		_sound((session.perfect + session.good - 1) % 4)
		return true
	return false

func _sound(lane: int) -> void:
	audio.play_sample(lane)

func _draw() -> void:
	RhythmView.draw(self)
