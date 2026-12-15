extends Node2D
## Owns short-lived effect sprites and caches validated packed-atlas frames.
const DEFINITIONS := {
	"strike": {"texture_path": "res://assets/effects/Impacts/symmetrical_impact_004/symmetrical_impact_004_small_yellow/spritesheet.png", "scale_factor": 2.6},
	"fire": {"texture_path": "res://assets/effects/Fire/fire_looping_004B/fire_looping_004B_small_orange/spritesheet.png", "scale_factor": 3.5},
	"magic": {"texture_path": "res://assets/effects/Magic Bursts/round_sparkle_burst_001/round_sparkle_burst_001_small_blue/spritesheet.png", "scale_factor": 3.5},
	"shield": {"texture_path": "res://assets/effects/Fantasy Spells/spell_defense_up_001/spell_defense_up_001_small_blue/spritesheet.png", "scale_factor": 2.6},
	"heal": {"texture_path": "res://assets/effects/Fantasy Spells/status_sparkling_001/status_sparkling_001_small_yellow/spritesheet.png", "scale_factor": 2.6},
}
@export var duration := 0.65
var _atlas_cache: Dictionary = {}

# Create a temporary effect sprite, play its sheet frames, and remove it when finished.
func play_effect(effect_name: String, point: Vector2) -> void:
	var atlas := _load_atlas(effect_name)
	if atlas.is_empty():
		return
	var sprite := Sprite2D.new()
	sprite.texture = atlas.texture
	sprite.region_enabled = true
	sprite.region_rect = atlas.frames[0]
	sprite.position = point
	sprite.scale = Vector2.ONE * float(atlas.scale_factor)
	add_child(sprite)
	# Bind to the transient sprite, so clearing it also cancels its animation.
	var animation := sprite.create_tween()
	var frames: Array[Rect2] = atlas.frames
	animation.tween_method(func(frame: float): sprite.region_rect = frames[mini(frames.size() - 1, int(frame))], 0.0, float(frames.size() - 1), duration)
	animation.tween_callback(sprite.queue_free)

func clear() -> void:
	for effect in get_children():
		effect.queue_free()

# Read the frame rectangles supplied beside the sprite sheet, then cache them for later uses.
func _load_atlas(effect_name: String) -> Dictionary:
	if _atlas_cache.has(effect_name):
		return _atlas_cache[effect_name]
	if not DEFINITIONS.has(effect_name):
		push_warning("Unknown battle effect: " + effect_name)
		return {}
	var definition: Dictionary = DEFINITIONS[effect_name]
	var texture := load(definition.texture_path) as Texture2D
	var metadata_path: String = str(definition.texture_path).replace(".png", ".txt")
	if texture == null or not FileAccess.file_exists(metadata_path):
		push_warning("Missing atlas for battle effect: " + effect_name)
		return {}
	var frames: Array[Rect2] = []
	for line in FileAccess.get_file_as_string(metadata_path).split("\n", false):
		var parts := line.strip_edges().split(" = ")
		if parts.size() != 2:
			continue
		var values := parts[1].split(" ", false)
		if values.size() != 4:
			continue
		var valid := true
		for value in values:
			valid = valid and value.is_valid_float()
		if not valid:
			continue
		var rect := Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
		# Ignore frame rectangles outside the image so bad sheet metadata cannot draw invalid regions.
		if rect.has_area() and Rect2(Vector2.ZERO, texture.get_size()).encloses(rect):
			frames.append(rect)
	if frames.is_empty():
		push_warning("No valid frames for battle effect: " + effect_name)
		return {}
	_atlas_cache[effect_name] = {"texture": texture, "frames": frames, "scale_factor": definition.scale_factor}
	return _atlas_cache[effect_name]

## One bounded burst, cancelled with the other transient effects on restart.
func play_crescendo(point: Vector2, allies: Array, crimson: bool = false) -> void:
	if not crimson:
		var chord := preload("res://combat/joint_resonance.gd").new()
		chord.target = point
		chord.origins = allies.duplicate()
		add_child(chord)
		return
	var tint := Color("e45e68") if crimson else Color("e8c779")
	for index in range(3):
		play_effect(["strike", "magic", "fire"][index], point + Vector2((index - 1) * 35, -25 * index))
	for origin in allies:
		var beam := Line2D.new()
		beam.width = 9.0
		beam.default_color = tint
		beam.points = PackedVector2Array([origin, point])
		add_child(beam)
		var tween := beam.create_tween()
		tween.tween_property(beam, "modulate:a", 0.0, 0.55)
		tween.tween_callback(beam.queue_free)
	var wash := Polygon2D.new()
	wash.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1200, 0), Vector2(1200, 800), Vector2(0, 800)])
	wash.color = Color(tint, 0.12)
	add_child(wash)
	var fade := wash.create_tween()
	fade.tween_property(wash, "modulate:a", 0.0, 0.45)
	fade.tween_callback(wash.queue_free)

func burst(kind: String, point: Vector2, power: float = 1.0, tint: Color = Color("ffd28a")) -> void:
	# Bound simultaneous procedural layers even during party-wide attacks.
	if get_child_count() >= 50:
		return
	var effect := preload("res://combat/impact_burst.gd").new()
	effect.kind = kind
	effect.position = point
	effect.tint = tint
	effect.power = clampf(power, .5, 1.6)
	add_child(effect)
