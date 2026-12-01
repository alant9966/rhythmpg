extends Node
## Restore map position and cleared encounters after every map load.
func _ready() -> void:
	var map := get_parent()
	get_node("/root/GameShell").register_scene(map)
	get_node("/root/EncounterFlow").restore_map.call_deferred(map)
