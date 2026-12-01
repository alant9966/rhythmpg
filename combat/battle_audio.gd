extends Node
## Battle music and impact playback. Streams and volumes stay in the editor.
@export var performance_volume_db := -19.0
@onready var music: AudioStreamPlayer = $BattleMusic
@onready var impact: AudioStreamPlayer = $ImpactSound
var _normal_volume_db := -17.0

# Remember the music volume set in the editor and replay the track whenever it ends.
func _ready() -> void:
	_normal_volume_db = music.volume_db
	music.finished.connect(music.play)
	music.play()

# Slightly lower the BGM for hit feedback. Its playback never follows the beatmap clock.
func set_performing(performing: bool) -> void:
	music.volume_db = performance_volume_db if performing else _normal_volume_db

func play_impact() -> void:
	impact.play()
