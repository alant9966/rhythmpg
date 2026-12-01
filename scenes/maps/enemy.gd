extends Area2D


# Start the combat scene when a character enters this encounter area.
func _on_body_entered(body: CharacterBody2D) -> void:
	get_tree().change_scene_to_file("res://scenes/combat.tscn")
