extends Resource
## Skill tier: song charts use its key and beat count, with fixed judgment windows.
@export_enum("simple", "standard", "advanced") var key := "standard"
@export var title := "Standard"
## Legacy tempo for independent overlays. Song-backed combat always uses the BGM's BPM.
@export_range(80.0, 180.0, 1.0) var bpm := 120.0
@export_range(4, 8, 4) var beats := 4
