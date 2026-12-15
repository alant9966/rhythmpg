extends SceneTree
## The opening must leave a full reading window, with no first-frame pile-up.
const Maps = preload("res://combat/combat_beatmaps.gd")
const Timing = preload("res://rhythm/rhythm_timing.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	for mode in ["piano", "guitar", "timpani"]:
		for tier in ["simple", "standard", "advanced"]:
			for variation in range(6):
				var notes := Maps.chart(mode, 3, variation, tier)
				var first: float = notes[0].time
				var entry := first - Timing.approach(mode)
				check(entry >= 0, "%s %s %d has a full approach before its first hit" % [mode, tier, variation])
				var opening_notes := notes.filter(func(note): return note.time <= first + 0.001)
				check(opening_notes.size() == 1, "%s %s %d introduces a single first note" % [mode, tier, variation])
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var hud = scene.hud
	hud._process(1.0)
	check(hud.actor_ring_opacity == 1.0, "Ring is fully visible during selection")
	var actor = scene.heroes[0]
	actor.position += Vector2(-40, -10)
	scene.stage.position = Vector2(30, 25)
	scene.stage.scale = Vector2.ONE * 1.05
	var point: Vector2 = hud.get_global_transform_with_canvas() * hud.actor_ring_position()
	check(point.is_equal_approx(actor.get_global_transform_with_canvas().origin), "Fading ring uses actual feet under actor/camera movement")
	hud.phase = "rhythm"
	hud._process(hud.actor_ring_fade_seconds / 2)
	check(hud.actor_ring_opacity > 0 and hud.actor_ring_opacity < 1, "Ring fades rather than abruptly disappearing")
	hud._process(hud.actor_ring_fade_seconds)
	check(hud.actor_ring_opacity == 0, "Ring is hidden during focus/rhythm animations")
	for phase in ["focus_return", "resolve", "enemy"]:
		hud.phase = phase
		hud._process(0.2)
		check(hud.actor_ring_opacity == 0, phase + " cannot revive a misplaced ring")
	scene.restart()
	hud._process(hud.actor_ring_fade_seconds)
	check(hud.actor_ring_opacity == 1.0, "Returning to selection restores the ring")
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.2).timeout
	print("Note entry and ring: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
