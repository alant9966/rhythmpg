extends SceneTree
const Content = preload("res://combat/tutorial_content.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run():
	root.get_node("Story").enabled = false
	var tutorials = root.get_node("Tutorials")
	var shell = root.get_node("GameShell")
	tutorials.seen.clear()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var age: float = tutorials.demo.age
	await create_timer(.12).timeout
	check(paused and tutorials.demo.age > age, "The visual demonstration animates while gameplay is frozen")
	check(scene.rhythm.session.notes.is_empty() and scene.battle.queued_actions.is_empty(), "Demo playback cannot load or score real notes")
	check(scene.audio.music.playing and not scene.audio.music.stream_paused, "Demo playback preserves quiet continuous music")
	var original: Array = tutorials.cards.duplicate(true)
	var pages: Array[Dictionary] = []
	for stage in range(1, 5): pages.append_array(Content.encounter(stage))
	check(shell.rebind("guitar_1", KEY_Q).is_empty(), "A demonstration can use custom bindings")
	pages.append_array(Content.instrument("guitar", shell, 5))
	pages.append_array(Content.instrument("piano", shell, 0))
	pages.append_array(Content.instrument("timpani", shell, 0))
	pages.append_array(Content.piano_holds())
	pages.append_array(Content.music_statuses(2))
	pages.append_array(Content.music_statuses(3))
	var card = tutorials.get_node("Screen/Card")
	for page in pages:
		tutorials.cards.assign([page])
		tutorials.card_index = 0
		tutorials._render()
		check(tutorials.demo.age == 0, "Each lesson starts its demonstration from the beginning")
		await Helpers.settle(self)
		check(tutorials.demo.mode == page.demo, "The lesson displays its matching demonstration")
		check(page.body.split(" ", false).size() <= 55, "Tutorial copy stays brief: " + page.title)
		check(card.size.y < 700 and card.size.x <= 500, "Animated lesson fits the game canvas: " + page.title)
		if page.demo == "guitar" and page.has("mask"):
			check(tutorials.demo.mask == 5 and page.body.contains("Q"), "Guitar shows the real fret shape and remapped keys")
	root.size = Vector2i(800, 600)
	await Helpers.settle(self)
	check(card.position.y >= 0 and card.position.y + card.size.y * card.scale.y <= root.get_visible_rect().size.y + 1, "The enlarged tutorial fits a smaller window")
	tutorials.cards.assign(original)
	tutorials.card_index = 0
	tutorials.cancel_for_menu()
	age = tutorials.demo.age
	await create_timer(.12).timeout
	check(tutorials.demo.age == age and not paused, "Hidden demonstrations stop and cancellation resumes gameplay")
	check(not tutorials.seen.has("fight_1"), "Cancelling does not mark a lesson complete")
	shell.reset_bindings()
	scene.queue_free()
	await create_timer(.2).timeout
	print("Tutorial demos: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
