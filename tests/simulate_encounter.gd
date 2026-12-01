extends SceneTree
const Balance = preload("res://tests/encounter_balance_helpers.gd")

func _initialize() -> void:
	for accuracy in [0.6, 0.7, 0.75, 0.85, 1.0]:
		for strategic in [false, true]:
			print("Accuracy %.0f%% / %s: %s" % [accuracy * 100, "strategic" if strategic else "basic attacks", Balance.simulate(accuracy, strategic)])
	quit()
