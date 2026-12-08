extends Node
## Battle music and impact playback. Streams and volumes stay in the editor.
@export var performance_volume_db := -19.0
@export var song: Resource = preload("res://combat/beatmaps/warden_song.tres")
@onready var music: AudioStreamPlayer = $BattleMusic
@onready var impact: AudioStreamPlayer = $ImpactSound
var _normal_volume_db := -17.0
var _previous_position := 0.0
var _loops := 0
var _audible_time := 0.0

# Native looping avoids the frame-sized gap caused by finished -> play callbacks.
func _ready() -> void:
	_normal_volume_db = music.volume_db
	configure_song(song)
	process_priority = -100

func configure_song(selected: Resource) -> void:
	music.stop()
	song = selected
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
	music.play()

func _process(_delta: float) -> void:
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
	music.volume_db = performance_volume_db if performing else _normal_volume_db

func play_impact() -> void:
	impact.play()
