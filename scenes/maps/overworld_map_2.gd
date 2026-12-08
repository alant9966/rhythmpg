extends Node2D

func _on_go_to_world_3_body_entered(body: Node2D) -> void:
	get_node("/root/EncounterFlow").travel(body, "res://scenes/maps/overworld_map_3.tscn", NodePath("static_enemy_2"))
