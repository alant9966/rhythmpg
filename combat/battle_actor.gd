extends Node2D
## Visuals and frame animations are authored in the reusable actor scene.
enum Motion { IDLE = 1, CHANT = 2, GUARD = 3, HURT = 4, ATTACK = 7,
	DRUM = 9, CAST = 10, VICTORY = 13, DEFEAT = 17 }

@export var executioner_sheet := false
@export var executioner_speed := 1.0
var _execution_time := 0.0
@export var idle_animation: StringName = &"idle"
@export var attack_motion: Motion = Motion.ATTACK
@export var preparation_motion: Motion = Motion.GUARD
@export var attack_effect := "strike"
@export var lunges_on_attack := false
@onready var sprite: Sprite2D = $Sprite
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var instrument: Sprite2D = $Instrument
var ground := Vector2.ZERO
var motion := -1
var flash := 0.0
var dead := false
const MOTIONS := {1: "idle", 2: "chant", 3: "guard", 4: "hurt", 7: "attack",
	9: "drum", 10: "cast", 13: "victory", 17: "defeat"}

# Remember the actor's editor position as the place to return after an attack.
func _ready() -> void:
	ground = position
	_sync_instrument()
	play(Motion.IDLE)

func prepare_for_performance() -> void:
	play(preparation_motion)

# Choose an animation from the actor scene without restarting the same pose every frame.
func play(value: int) -> void:
	if executioner_sheet:
		if motion != value:
			_execution_time = 0.0
		motion = value
		animation_player.stop()
		return
	if motion == value and (animation_player.is_playing() or value in [Motion.HURT, Motion.ATTACK, Motion.CAST, Motion.DEFEAT]):
		return
	motion = value
	sprite.offset = Vector2.ZERO
	sprite.scale = Vector2.ONE
	animation_player.play(idle_animation if value == Motion.IDLE else MOTIONS.get(value, "idle"))

# Fade the brief hit flash, dim fallen actors, and hide their instrument props.
func _process(delta: float) -> void:
	if executioner_sheet:
		_execution_time += delta * executioner_speed
		var row := 0
		var count := 8
		var looping := false
		match motion:
			Motion.IDLE, Motion.GUARD, Motion.CHANT: looping = true
			Motion.ATTACK: row = 3; count = 12
			Motion.CAST: row = 2; count = 10
			Motion.HURT: row = 4; count = 4
			Motion.DEFEAT: row = 5; count = 6
		var frame_number := int(_execution_time * 12)
		sprite.frame = row * 12 + (frame_number % count if looping else mini(frame_number, count - 1))
	flash = maxf(0, flash - delta)
	sprite.modulate = Color(3, 1.5, 1.2) if flash > 0 else (Color("858595") if dead else Color.WHITE)
	_sync_instrument()

# The instrument scene handles floating. Keep it attached during movement/focus, and hide it on defeat.
func _sync_instrument() -> void:
	instrument.visible = instrument.texture != null and not dead
