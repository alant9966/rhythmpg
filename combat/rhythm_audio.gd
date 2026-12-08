extends Node
## Hit-sample voices; optional independent audio clock for standalone overlays.
@onready var player: AudioStreamPlayer = $BackingTrack
@export var sound_set: Resource = preload("res://rhythm/hit_sounds.tres")
var voices: Array[AudioStreamPlayer] = []
var tempo_scale := 1.0
var samples: Array[AudioStream] = []

func _ready() -> void:
	for voice in $Voices.get_children():
		voice.volume_db = sound_set.volume_db
		voices.append(voice as AudioStreamPlayer)

# Reuse the scene audio nodes for an inaudible clock and shared percussion hit sounds.
func load_instrument(_instrument: String, speed: float = 1.0, independent_clock: bool = true) -> void:
	stop()
	tempo_scale = speed
	player.pitch_scale = speed
	for voice in voices:
		voice.pitch_scale = 1.0 # Percussion keeps its natural timbre at every difficulty.
	samples.assign(sound_set.samples)
	player.stream = sound_set.timing_stream if independent_clock else null
	player.stream_paused = false

func play_backing() -> void:
	player.play()

func stop() -> void:
	player.stop()
	for voice in voices:
		voice.stop()

# Playback position counts source seconds; divide by tempo to recover elapsed seconds.
# Estimate what the player currently hears, accounting for audio buffering and never moving time backward.
func clock(current_time: float) -> float:
	return maxf(current_time, player.get_playback_position() / tempo_scale + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())

# Use an idle sound player so simultaneous notes can ring together without cutting each other off.
func play_sample(lane: int) -> void:
	if lane < 0 or lane >= samples.size():
		return
	for voice in voices:
		if not voice.playing:
			voice.stream = samples[lane]
			voice.stream_paused = false
			voice.play()
			return
