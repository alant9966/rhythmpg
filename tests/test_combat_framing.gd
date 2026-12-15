extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func painted_rect(scene: Node) -> Rect2:
	var background: Sprite2D = scene.get_node("Battlefield/Background")
	return scene.stage.transform * background.transform * Rect2(Vector2.ZERO, background.texture.get_size())
func run():
	root.get_node("Story").enabled = false
	root.get_node("Tutorials").enabled = false
	var scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "executioner"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var matte = scene.get_node("CombatFrame/Strips")
	var design := Rect2(0, 0, 1200, 800)
	check(scene.get_node("ScreenBackdrop") is Control and not scene.get_node("ScreenBackdrop") is TextureRect, "Viewport framing does not stretch a second forest behind the stage")
	check(painted_rect(scene).encloses(design), "The painted stage covers the full height before the HUD fades")
	for window in [Vector2i(1920,1080), Vector2i(2560,1080), Vector2i(1200,800), Vector2i(800,1000)]:
		root.size = window
		await Helpers.settle(self)
		var content: Rect2 = matte.content_rect()
		var viewport: Rect2 = matte.get_viewport_rect()
		check(is_equal_approx(content.size.x / content.size.y, 1.5), "The authored combat aspect ratio is preserved")
		var area := content.get_area()
		for strip in matte.strips():
			area += strip.get_area()
			check(strip.intersection(content).get_area() < .01, "The matte does not hide the fitted UI")
		check(absf(area - viewport.get_area()) < 2, "Static strips cover all space beyond the battle canvas")
	var stationary: Array = matte.strips().duplicate()
	var regions: Array = stationary.map(func(strip): return matte.source_region(strip))
	for actor in scene.heroes:
		scene.focus.begin(actor)
		for tick in range(24):
			scene.focus.transition.custom_step(.05)
			check(painted_rect(scene).grow(.01).encloses(design), "No unpainted edge is exposed during focus: " + actor.name)
		check(scene.hud.modulate.a == 0 and scene.rhythm.gameplay_revealed, "Rhythm reveals after the early HUD fade and camera transition")
		check(matte.strips() == stationary, "Camera movement cannot move the side strips")
		check(stationary.map(func(strip): return matte.source_region(strip)) == regions, "Background crops stay static throughout the zoom")
		scene.focus.reset()
	check(scene.hud.modulate.a == 1 and painted_rect(scene).encloses(design), "Reset restores the full-height backdrop and HUD")
	scene.stage.shake(14)
	for tick in range(6):
		await create_timer(.03).timeout
		check(painted_rect(scene).encloses(design), "Backdrop overscan also covers combat shake")
	scene.restart()
	scene.queue_free()
	await create_timer(.2).timeout
	print("Combat framing: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
