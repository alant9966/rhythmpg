extends Resource
## An editable combat rhythm tier. Judgement windows stay the same across tiers.
@export_enum("simple", "standard", "advanced") var key := "standard"
@export var title := "Standard"
@export_range(80.0, 180.0, 1.0) var bpm := 120.0
@export_range(4, 8, 4) var beats := 4
