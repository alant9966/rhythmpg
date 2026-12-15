extends Node2D
## Full-height backdrop coverage and battlefield shake for the authored composition.
var elapsed := 0.0
var _shake_tween: Tween

func _ready() -> void:
	# Cover the full design height, including the area hidden by the planning HUD.
	# A small safety margin also keeps shake from exposing an unpainted edge.
	var backdrop: Sprite2D = $Background
	var texture_size := backdrop.texture.get_size()
	var coverage := Vector2(1200, 800) + Vector2.ONE * 32
	backdrop.scale = Vector2.ONE * maxf(coverage.x / texture_size.x, coverage.y / texture_size.y)
	backdrop.position = (Vector2(1200, 800) - texture_size * backdrop.scale) * .5

# Move the battlefield briefly from side to side to make an impact feel stronger.
func shake(strength: float) -> void:
	cancel_shake()
	_shake_tween = create_tween()
	for step in range(6):
		var direction := -1.0 if step % 2 else 1.0
		_shake_tween.tween_property(self, "position", Vector2(minf(strength, 14) * direction, -minf(strength, 14) * 0.4) * (1.0 - step / 6.0), 0.025)
	_shake_tween.tween_property(self, "position", Vector2.ZERO, 0.08)

# Stop a previous shake and put the battlefield back at its normal origin.
func cancel_shake() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	position = Vector2.ZERO

func _process(delta: float) -> void:
	elapsed += delta
