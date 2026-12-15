extends Node
## Battle music and impact playback. Streams and volumes stay in the editor.
@export var performance_volume_db := -19.0
@export var song: Resource = preload("res://combat/beatmaps/warden_song.tres")
@onready var music: AudioStreamPlayer = $BattleMusic
@onready var impact: AudioStreamPlayer = $ImpactSound
var combat_voices: Array[AudioStreamPlayer] = []
var combat_sounds: Dictionary = {}
var _accent_cycle := 0
var status_bus: StringName = &"Master"
var _normal_volume_db := -17.0
var _song_gain_db := 0.0
var _previous_position := 0.0
var _loops := 0
var _audible_time := 0.0
var _unexpected_silence := 0.0
var _music_expected := false

# Native looping avoids the frame-sized gap caused by finished -> play callbacks.
func _ready() -> void:
	# Keep sampling loop wraps while tutorial gameplay is frozen. Normal pause
	# still freezes this clock through stream_paused, as before.
	process_mode = Node.PROCESS_MODE_ALWAYS
	status_bus = StringName("RhythmStatus_%d" % get_instance_id())
	AudioServer.add_bus()
	var bus_index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_index, status_bus)
	AudioServer.set_bus_send(bus_index, &"Master")
	var filter := AudioEffectLowPassFilter.new()
	filter.cutoff_hz = 1200.0
	AudioServer.add_bus_effect(bus_index, filter)
	AudioServer.set_bus_effect_enabled(bus_index, 0, false)
	music.bus = status_bus
	_normal_volume_db = music.volume_db
	configure_song(song)
	process_priority = -100
	for id in ["strike", "magic", "thunder", "guard", "heal", "charge", "critical", "finale"]:
		combat_sounds[id] = load("res://audio/combat_fx/%s.wav" % id)
	for index in range(6):
		var voice := AudioStreamPlayer.new()
		voice.name = "CombatAccent%d" % index
		voice.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(voice)
		combat_voices.append(voice)

func configure_song(selected: Resource) -> void:
	music.stop()
	song = selected
	_song_gain_db = 4.0 if selected.resource_path.ends_with("warden_song.tres") else 0.0
	set_performing(false)
	music.stream = song.stream
	assert(music.stream == song.stream, "BattleMusic must match its authored song beatmaps.")
	assert(music.pitch_scale == 1.0, "Song beatmaps require normal-speed BGM.")
	music.stream = music.stream.duplicate()
	if music.stream is AudioStreamWAV:
		music.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music.stream.loop_begin = 0
		music.stream.loop_end = roundi(music.stream.get_length() * music.stream.mix_rate)
	elif music.stream is AudioStreamMP3 or music.stream is AudioStreamOggVorbis:
		music.stream.loop = true
		music.stream.loop_offset = 0.0
	else:
		assert(false, "Configure native looping for this music format.")
	_previous_position = 0.0
	_loops = 0
	_audible_time = 0.0
	_unexpected_silence = 0.0
	_music_expected = true
	music.stream_paused = false
	music.play()

func _process(delta: float) -> void:
	# Recover an unexpectedly ended decoder/device playback without restarting the
	# song clock or interfering with intentional pause/tutorial audio handling.
	if _music_expected and not is_queued_for_deletion() and not get_tree().paused and not music.stream_paused and not music.playing:
		_unexpected_silence += delta
		if _unexpected_silence >= .3:
			var length: float = song.loop_seconds()
			var position := fposmod(_audible_time, length)
			_loops = floori(_audible_time / length)
			_previous_position = position
			music.play(position)
			_unexpected_silence = 0.0
			push_warning("Battle music unexpectedly stopped; resumed at the current song phase.")
	else:
		_unexpected_silence = 0.0
	song_time()

## Unwrapped speaker time. Sample raw playback before latency correction so the output
## buffer may cross the loop while the listener is still hearing its previous ending.
func song_time() -> float:
	if not music.playing or music.stream_paused:
		return _audible_time
	var position := music.get_playback_position()
	var length: float = song.loop_seconds()
	if position < _previous_position - length * 0.5:
		_loops += 1
	_previous_position = position
	var heard: float = _loops * length + position + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	_audible_time = maxf(_audible_time, heard)
	return _audible_time

# Slightly lower the BGM for hit feedback without changing the shared clock.
func set_performing(performing: bool) -> void:
	music.volume_db = (performance_volume_db if performing else _normal_volume_db) + _song_gain_db

func play_impact() -> void:
	play_combat("strike")

func play_combat(id: String, emphasis: bool = false) -> void:
	if not combat_sounds.has(id): return
	for voice in combat_voices:
		if not voice.playing:
			voice.stream = combat_sounds[id]
			voice.volume_db = -16.0 if emphasis else -20.0
			voice.pitch_scale = [.96, 1.0, 1.04][_accent_cycle % 3] if id in ["strike", "thunder", "guard"] else 1.0
			_accent_cycle += 1
			voice.play()
			return

func stop_combat() -> void:
	impact.stop()
	for voice in combat_voices:
		voice.stop()

func set_rhythm_muffle(muffled: bool) -> void:
	var index := AudioServer.get_bus_index(status_bus)
	if index > 0:
		AudioServer.set_bus_effect_enabled(index, 0, muffled)
func _exit_tree() -> void:
	_music_expected = false
	music.stop()
	var index := AudioServer.get_bus_index(status_bus)
	if index > 0:
		AudioServer.remove_bus(index)
