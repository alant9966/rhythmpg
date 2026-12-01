extends Node2D
## Visual energy earned by real note hits. This node never applies damage or statuses.
@export var enemy: Node2D
@export var float_height := 3.5
@export_range(0.0, 0.5, 0.01) var glow_opacity := 0.18
@onready var release_effect: Node2D = $ChargedRelease
var _instrument := "guitar"
@onready var pool: Array[Node] = $Particles.get_children()
var performer: Node2D
var phase := "idle"
var hit_count := 0
var _time := 0.0
var _color := Color.WHITE
var _notes: Array[Dictionary] = []

func begin(actor: Node2D, instrument: String) -> void:
	clear()
	performer = actor
	_instrument = instrument
	phase = "gather"
	_color = {"piano": Color("abc7ff"), "guitar": Color("f5cf85"), "timpani": Color("88dbd3")}.get(instrument, Color.WHITE)

# Reuse one editor-authored sprite for each successful note head, including each key in a chord.
func add_note(_hit: Dictionary) -> void:
	if phase != "gather" or not is_instance_valid(performer) or _notes.size() >= pool.size():
		return
	var sprite: Sprite2D = pool[_notes.size()]
	var angle := hit_count * 2.39996 - PI / 2
	var offset := Vector2(cos(angle) * (46 + hit_count % 3 * 7), sin(angle) * (52 + hit_count % 2 * 8))
	var center := to_local(performer.to_global(Vector2(0, -22)))
	_notes.append({"sprite": sprite, "offset": offset, "age": 0.0,
		"origin": center, "size": sprite.scale, "index": hit_count})
	sprite.position = center + offset * 0.4
	sprite.modulate = _color
	sprite.show()
	hit_count += 1

# Collapse the earned notes into the instrument while the camera returns to battle.
func hold_charge() -> void:
	if phase != "gather" or hit_count == 0:
		return
	phase = "charge"
	release_effect.charge(_instrument, _color, hit_count)
	for note in _notes:
		note.origin = note.sprite.position
		note.age = 0.0

func has_charge(actor: Node2D) -> bool:
	return performer == actor and hit_count > 0 and phase == "charge"

# Presentation calls this at the swing/cast/strike release frame.
func release_attack(skill: String, perfect: bool) -> void:
	if phase != "charge":
		return
	phase = "release"
	for sprite in pool:
		sprite.hide()
	var start := _anchor()
	var target := to_local(enemy.to_global(Vector2(0, -3 if _instrument == "timpani" else -24)))
	release_effect.release(start, target, perfect, skill)

# Support skills unfold their charge locally; misses fade without sending an attack.
func finish() -> void:
	if phase not in ["gather", "charge"]:
		return
	phase = "dissipate"
	release_effect.clear()
	for note in _notes:
		note.sprite.show()
		note.origin = note.sprite.position
		note.age = 0.0

func _anchor() -> Vector2:
	if _instrument == "timpani":
		return to_local(performer.to_global(Vector2(0, -3)))
	return to_local(performer.instrument.global_position)

func clear() -> void:
	for note in _notes:
		note.sprite.scale = note.size
	for sprite in pool:
		sprite.hide()
	release_effect.clear()
	_notes.clear()
	performer = null
	phase = "idle"
	hit_count = 0
	_time = 0.0
	queue_redraw()

# Soft halos and small glints make earned notes readable without covering the performer.
func _draw() -> void:
	for note in _notes:
		var sprite: Sprite2D = note.sprite
		if not sprite.visible or sprite.modulate.a <= 0:
			continue
		var alpha: float = sprite.modulate.a
		draw_circle(sprite.position, 8, Color(_color, glow_opacity * alpha))
		var glint: Vector2 = sprite.position + Vector2(7, -7 + sin(_time * 4 + note.index) * 2)
		var color := Color(_color, alpha * (0.45 + sin(_time * 5 + note.index) * 0.2))
		draw_line(glint - Vector2(2, 0), glint + Vector2(2, 0), color, 1.0, true)
		draw_line(glint - Vector2(0, 2), glint + Vector2(0, 2), color, 1.0, true)

func _process(delta: float) -> void:
	_time += delta
	for note in _notes:
		var sprite: Sprite2D = note.sprite
		if not sprite.visible:
			continue
		note.age += delta
		var bob := Vector2(0, sin(_time * 2.8 + note.index) * float_height)
		if phase == "gather" and is_instance_valid(performer):
			var center := to_local(performer.to_global(Vector2(0, -22)))
			var appear := clampf(note.age / 0.18, 0, 1)
			sprite.position = center + note.offset * lerpf(0.4, 1.0, sin(appear * PI / 2)) + bob
			sprite.scale = note.size * lerpf(0.5, 1.0, appear)
			sprite.modulate = Color(_color, appear)
		elif phase == "charge" and is_instance_valid(performer):
			var progress := clampf(note.age / release_effect.charge_seconds, 0, 1)
			sprite.position = Vector2(note.origin).lerp(_anchor(), sin(progress * PI / 2))
			sprite.scale = note.size * lerpf(1.0, 0.3, progress)
			sprite.modulate = Color(_color, 1.0 - progress)
		elif phase == "dissipate":
			var progress := clampf(note.age / 0.55, 0, 1)
			sprite.position = note.origin + note.offset * progress * 0.25 + Vector2(0, -16 * progress) + bob
			sprite.modulate = Color(_color, 1.0 - progress)
			sprite.scale = note.size * lerpf(1.0, 0.6, progress)
			if progress >= 1:
				sprite.hide()
	if phase == "charge" and is_instance_valid(performer):
		release_effect.position = _anchor()
	if phase == "release" and release_effect.phase == "idle":
		clear()
	if phase == "dissipate" and pool.all(func(sprite): return not sprite.visible):
		clear()
	queue_redraw()

