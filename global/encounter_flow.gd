extends Node
## Keep the originating map alive as plain data while its combat scene is open.
const DEFAULT_MAP := "res://scenes/maps/overworld_map_1.tscn"
const MAPS := [DEFAULT_MAP, "res://scenes/maps/overworld_map_2.tscn", "res://scenes/maps/overworld_map_3.tscn", "res://scenes/maps/overworld_map_4.tscn"]
var origin: Dictionary = {}
var pending_return: Dictionary = {}
var defeated: Dictionary = {}
var pending_encounter_id := ""
var transition_pending := false
var _transition_generation := 0

func scene_ready() -> void:
	# Invalidate callbacks belonging to a scene that has already been replaced.
	_transition_generation += 1
	transition_pending = false

func is_defeated(map_path: String, encounter_path: NodePath) -> bool:
	return encounter_path in defeated.get(map_path, [])

func _can_leave_map(body: Node2D) -> bool:
	var map := get_tree().current_scene
	return not transition_pending and not get_tree().paused and map != null and map.scene_file_path in MAPS and body is CharacterBody2D and body == map.get_node_or_null("Warrior")

func travel(body: Node2D, destination: String, required_encounter: NodePath) -> bool:
	if not _can_leave_map(body) or destination not in MAPS:
		return false
	var map := get_tree().current_scene
	if not is_defeated(map.scene_file_path, required_encounter):
		return false
	origin.clear()
	pending_return.clear()
	pending_encounter_id = ""
	_queue_transition(destination)
	return true

func _queue_transition(destination: String) -> void:
	transition_pending = true
	_transition_generation += 1
	_perform_transition.call_deferred(weakref(get_tree().current_scene), destination, _transition_generation)

func _perform_transition(source: WeakRef, destination: String, generation: int) -> void:
	if generation != _transition_generation:
		return
	if source.get_ref() == null or source.get_ref() != get_tree().current_scene:
		transition_pending = false
		return
	var error := get_tree().change_scene_to_file(destination)
	if error != OK:
		transition_pending = false
		push_error("Could not load %s (error %d)." % [destination, error])

func capture_origin() -> Dictionary:
	if origin.is_empty():
		return {}
	return {"scene": origin.scene, "player": str(origin.player), "encounter": str(origin.encounter),
		"position": [origin.position.x, origin.position.y]}

func restore_origin(saved: Dictionary) -> void:
	if saved.is_empty():
		origin.clear()
		return
	origin = {"scene": saved.scene, "player": NodePath(saved.player), "encounter": NodePath(saved.encounter),
		"position": Vector2(saved.position[0], saved.position[1])}

func begin(player: CharacterBody2D, encounter: Node) -> bool:
	if not _can_leave_map(player):
		return false
	var map := get_tree().current_scene
	if not map.is_ancestor_of(encounter) or is_defeated(map.scene_file_path, map.get_path_to(encounter)):
		return false
	var prerequisite = encounter.get("required_encounter")
	if prerequisite is NodePath and not prerequisite.is_empty() and not is_defeated(map.scene_file_path, prerequisite):
		return false
	pending_encounter_id = str(encounter.get("encounter_id"))
	origin = {"scene": map.scene_file_path, "player": map.get_path_to(player),
		"position": player.position, "encounter": map.get_path_to(encounter), "encounter_id": pending_encounter_id}
	_queue_transition("res://scenes/combat.tscn")
	return true

# Called only after victory. Remember the defeated trigger so arriving cannot restart combat.
func return_after_victory() -> void:
	var scene := get_tree().current_scene
	if transition_pending or scene == null or scene.scene_file_path != "res://scenes/combat.tscn" or scene.get("phase") != "victory":
		return
	var boss_index: int = ["warden", "witch", "king", "executioner"].find(scene.get("encounter_id"))
	boss_index = maxi(0, boss_index)
	var destination: String = origin.get("scene", MAPS[boss_index])
	var encounter: NodePath = origin.get("encounter", NodePath("static_enemy_%d" % (boss_index + 1)))
	var cleared: Array = defeated.get(destination, [])
	if encounter not in cleared:
		cleared.append(encounter)
	defeated[destination] = cleared
	pending_return = origin.duplicate()
	origin.clear()
	get_node("/root/Story").pending = str(scene.get("encounter_id"))
	_queue_transition(destination)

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

	if not map.has_node("PartyFollowers"):
		var party := preload("res://global/overworld_party.gd").new()
		party.name = "PartyFollowers"
		map.add_child(party)
	get_node("/root/Story").map_ready(map)
