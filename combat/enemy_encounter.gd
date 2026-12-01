extends Resource
## Balance and move order live in an Inspector-editable resource, not UI code.
@export_range(1, 100000) var maximum_hp := 1200
@export_range(0, 999) var attack := 55
@export var defense := 12
@export var resistance := 10
@export var dexterity := 13
@export_range(0.0, 1.0) var fury_threshold := 0.35
@export var fury_multiplier := 1.2
@export var rotation: Array[Resource] = []
@export var charged_attack: Resource
