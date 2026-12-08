extends Node2D

func _on_go_to_world_3_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		get_tree().change_scene_to_file.call_deferred("res://scenes/maps/overworld_map_3.tscn")
