extends Node2D
## Works on an Area2D itself or a Node2D container with an assigned trigger.
@export var encounter_area: Area2D
@export_enum("warden", "witch", "king", "executioner") var encounter_id := "warden"
@export var required_encounter: NodePath
var _entering_combat := false

func _ready() -> void:
	var trigger := encounter_area if encounter_area != null else self as Area2D
	if trigger != null and not trigger.body_entered.is_connected(_on_body_entered):
		trigger.body_entered.connect(_on_body_entered)

# Ignore scenery bodies and defer the scene change until physics has finished.
func _on_body_entered(body: Node2D) -> void:
	if not required_encounter.is_empty() and not get_node("/root/EncounterFlow").is_defeated(get_tree().current_scene.scene_file_path, required_encounter):
		return
	if not body is CharacterBody2D or _entering_combat:
		return
	_entering_combat = get_node("/root/EncounterFlow").begin(body, self)
