extends Node2D
## Scenery is authored in the editor; this node owns only battlefield shake.
var elapsed := 0.0
var _shake_tween: Tween

# Move the battlefield briefly from side to side to make an impact feel stronger.
func shake(strength: float) -> void:
	cancel_shake()
	_shake_tween = create_tween()
	for step in range(4):
		var direction := -1.0 if step % 2 else 1.0
		_shake_tween.tween_property(self, "position", Vector2(strength * direction, -strength * 0.4), 0.035)
	_shake_tween.tween_property(self, "position", Vector2.ZERO, 0.08)

# Stop a previous shake and put the battlefield back at its normal origin.
func cancel_shake() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	position = Vector2.ZERO

func _process(delta: float) -> void:
	elapsed += delta
