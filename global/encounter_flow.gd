extends Node
## Keep the originating map alive as plain data while its combat scene is open.
const DEFAULT_MAP := "res://scenes/maps/overworld_map_1.tscn"
var origin: Dictionary = {}
var pending_return: Dictionary = {}
var defeated: Dictionary = {}

func begin(player: CharacterBody2D, encounter: Node) -> void:
	var map := get_tree().current_scene
	origin = {"scene": map.scene_file_path, "player": map.get_path_to(player),
		"position": player.position, "encounter": map.get_path_to(encounter)}

# Called only after victory. Remember the defeated trigger so arriving cannot restart combat.
func return_after_victory() -> void:
	var destination: String = origin.get("scene", DEFAULT_MAP)
	var encounter: NodePath = origin.get("encounter", NodePath("static_enemy_1"))
	var cleared: Array = defeated.get(destination, [])
	if encounter not in cleared:
		cleared.append(encounter)
	defeated[destination] = cleared
	pending_return = origin.duplicate()
	origin.clear()
	get_tree().change_scene_to_file(destination)

# The authored map component calls this after its actors and triggers are ready.
func restore_map(map: Node) -> void:
	for path in defeated.get(map.scene_file_path, []):
		var encounter := map.get_node_or_null(path)
		if encounter != null:
			# Detach physics bodies before restoring a player who stood inside the trigger.
			encounter.get_parent().remove_child(encounter)
			encounter.queue_free()
	if pending_return.get("scene", "") == map.scene_file_path:
		var player := map.get_node_or_null(pending_return.player) as CharacterBody2D
		if player != null:
			player.position = pending_return.position
			player.velocity = Vector2.ZERO
		pending_return.clear()
