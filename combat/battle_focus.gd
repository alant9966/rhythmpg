extends Node

## Owns camera framing, actor layering, HUD fades, and the rhythm reveal boundary.
@export var stage: Node2D
@export var hud: Control
@export var rhythm: Control
@export var backdrop: Sprite2D
@export var actor_feet := Vector2(965, 535)

@export_range(1.0, 1.4, 0.01) var camera_zoom := 1.05
@export_range(1.0, 1.4, 0.01) var actor_zoom := 1.04
@export_range(0.2, 2.0, 0.05) var zoom_in_seconds := 1.1
@export_range(0.2, 2.0, 0.05) var zoom_out_seconds := 1.0
@export_range(0.1, 0.5, 0.05) var hud_fade_seconds := 0.25
@export_range(0.1, 0.8, 0.05) var hud_fade_out_seconds := 0.45

var active_actor: Node2D
var transition: Tween
var _restore: Dictionary = {}

func _ready() -> void:
	assert(
		stage != null and hud != null and rhythm != null and backdrop != null,
		"Assign RhythmFocus stage, HUD, rhythm, and backdrop in the Inspector."
	)

# Remember the normal view before bringing the active actor forward and dimming the scene.
func begin(actor: Node2D) -> void:
	reset()
	active_actor = actor
	_restore = {
		"stage_position": stage.position, "stage_scale": stage.scale,
		"actor_scale": actor.scale, "z_index": actor.z_index, "z_relative": actor.z_as_relative,
		"background_scale": backdrop.scale, "background_position": backdrop.position
	}
	
	# Lift the real actor, including its props, above the full-scene dimmer.
	actor.z_as_relative = false
	actor.z_index = 40
	rhythm.gameplay_revealed = false
	rhythm.presentation_weight = 0.0
	
	transition = create_tween().set_parallel(true)
	transition.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	transition.tween_property(rhythm, "presentation_weight", 1.0, zoom_in_seconds)
	transition.tween_property(stage, "scale", Vector2.ONE * camera_zoom, zoom_in_seconds)
	transition.tween_property(stage, "position", actor_feet - actor.ground * camera_zoom, zoom_in_seconds)
	transition.tween_property(actor, "scale", actor.scale * actor_zoom, zoom_in_seconds)
	
	# Overscan the painted backdrop so the camera pan never reveals empty edges.
	var center := backdrop.position + backdrop.texture.get_size() * backdrop.scale * 0.5
	var enlarged := backdrop.scale * 1.35
	
	transition.tween_property(backdrop, "scale", enlarged, zoom_in_seconds)
	transition.tween_property(backdrop, "position", center - backdrop.texture.get_size() * enlarged * 0.5, zoom_in_seconds)
	
	# The backdrop already fills the stage: clear the UI as soon as focus begins.
	transition.tween_property(hud, "modulate:a", 0.0, hud_fade_out_seconds)
	
	# Do not reveal notes until the menu fade is completely finished; the two must never overlap.
	transition.chain().tween_callback(rhythm.reveal_gameplay)

# Joint relay handoff keeps the zoom, backdrop, and HUD treatment in place.
func switch_actor(actor: Node2D) -> void:
	if transition and transition.is_valid():
		transition.kill()
	if is_instance_valid(active_actor):
		active_actor.scale = _restore.actor_scale
		active_actor.z_index = _restore.z_index
		active_actor.z_as_relative = _restore.z_relative
	_restore.actor_scale = actor.scale
	_restore.z_index = actor.z_index
	_restore.z_relative = actor.z_as_relative
	active_actor = actor
	actor.z_as_relative = false
	actor.z_index = 40
	rhythm.gameplay_revealed = false
	rhythm.presentation_weight = 1.0
	transition = create_tween().set_parallel(true)
	transition.tween_property(stage, "position", actor_feet - actor.ground * stage.scale.x, .18)
	transition.tween_property(actor, "scale", actor.scale * actor_zoom, .18)
	transition.chain().tween_callback(rhythm.reveal_gameplay)

# Hide the rhythm game and restore the menu near the end of the camera return.
func return_to_battle() -> void:
	if transition and transition.is_valid():
		transition.kill()
		
	rhythm.begin_outro()
	transition = create_tween().set_parallel(true)
	transition.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	transition.tween_property(hud, "modulate:a", 1.0, hud_fade_seconds).set_delay(maxf(0, zoom_out_seconds - hud_fade_seconds))
	transition.tween_property(stage, "scale", _restore.stage_scale, zoom_out_seconds)
	transition.tween_property(stage, "position", _restore.stage_position, zoom_out_seconds)
	transition.tween_property(active_actor, "scale", _restore.actor_scale, zoom_out_seconds)
	transition.tween_property(backdrop, "scale", _restore.background_scale, zoom_out_seconds)
	transition.tween_property(backdrop, "position", _restore.background_position, zoom_out_seconds)
	transition.tween_property(rhythm, "presentation_weight", 0.0, zoom_out_seconds)
	
	# This timer pauses with gameplay and still completes safely if restart kills the tween.
	await get_tree().create_timer(maxf(hud_fade_seconds, zoom_out_seconds), false).timeout

# Restore the exact saved positions, sizes, and drawing order, including after a restart.
func reset() -> void:
	if transition and transition.is_valid():
		transition.kill()
		
	if is_instance_valid(active_actor) and not _restore.is_empty():
		active_actor.scale = _restore.actor_scale
		active_actor.z_index = _restore.z_index
		active_actor.z_as_relative = _restore.z_relative
		stage.position = _restore.stage_position
		stage.scale = _restore.stage_scale
		backdrop.scale = _restore.background_scale
		backdrop.position = _restore.background_position
	
	active_actor = null
	_restore.clear()
	hud.modulate.a = 1.0
	rhythm.end_outro()
