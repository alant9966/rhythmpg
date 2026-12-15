extends Node
var playing: bool:
	get: return get_node("/root/WorldMusic").player.playing
func _ready() -> void:
	get_node("/root/WorldMusic").enter_map()
