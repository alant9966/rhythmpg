extends Node
var player: AudioStreamPlayer
var resume_position := 0.0
func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.name = "OverworldMusic"
	player.stream = preload("res://audio/bgm/field_theme_1.wav").duplicate()
	player.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	player.stream.loop_end = roundi(player.stream.get_length() * player.stream.mix_rate)
	player.volume_db = -12.0
	add_child(player)
func enter_map() -> void:
	if not player.playing:
		player.play(resume_position)
func suspend() -> void:
	if player.playing:
		resume_position = player.get_playback_position()
		player.stop()
func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path not in preload("res://global/encounter_flow.gd").MAPS:
		suspend()

func _exit_tree() -> void:
	player.stop()
