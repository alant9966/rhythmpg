extends Node
## Audio clock and sample voices for a rhythm performance; nodes live in the scene.
@onready var player: AudioStreamPlayer = $BackingTrack
var voices: Array[AudioStreamPlayer] = []
var tempo_scale := 1.0
var samples: Array[AudioStream] = []

func _ready() -> void:
	for voice in $Voices.get_children():
		voices.append(voice as AudioStreamPlayer)

# Load this instrument's backing track and note sounds, reusing the audio nodes from the scene.
func load_instrument(instrument: String, speed: float = 1.0) -> void:
	stop()
	tempo_scale = speed
	player.pitch_scale = speed
	for voice in voices:
		voice.pitch_scale = speed
	samples.clear()
	for lane in range(4):
		samples.append(load("res://audio/%s_%d.wav" % [instrument, lane]) as AudioStream)
	player.stream = load("res://audio/combat_%s.wav" % instrument) as AudioStream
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
