extends Node2D

func _go_to_world_2_body_entered(body: Node2D) -> void:
	get_node("/root/EncounterFlow").travel(body, "res://scenes/maps/overworld_map_2.tscn", NodePath("static_enemy_1"))
