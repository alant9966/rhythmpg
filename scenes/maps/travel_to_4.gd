extends Area2D
func _ready():
    body_entered.connect(func(body): get_node("/root/EncounterFlow").travel(body, "res://scenes/maps/overworld_map_4.tscn", NodePath("static_enemy_3")))
