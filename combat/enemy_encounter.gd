extends Resource
@export var id := "warden"
@export_range(1, 3, 1) var progression_stage := 1
@export var title := "The Hollow Warden"
@export var introduction := "An ancient sentinel bars the woodland passage."
@export var opening_banner := "The Warden stirs. Rowan takes the lead."
@export var texture: Texture2D = preload("res://assets/enemies/Monster_4 SV Battler.png")
@export var song: Resource = preload("res://combat/beatmaps/warden_song.tres")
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
