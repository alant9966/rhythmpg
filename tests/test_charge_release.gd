extends SceneTree
## Exercise the real action sequence: charge, release, and one synchronized impact.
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

func plan(scene: Node, actor: int, skill: int = 1) -> void:
	for hero in scene.battle.party:
		hero.dexterity = 1
	scene.battle.enemy.dexterity = 1
	scene.battle.party[actor].dexterity = 50
	for index in range(3):
		scene.choose_action(skill if index == actor else 3)

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var notes = scene.performance_notes
	var release = notes.release_effect
	for actor in range(3):
		scene.restart()
		plan(scene, actor)
		var mp: int = scene.battle.party[actor].mp
		var action: Dictionary = scene.battle.actions(actor)[1]
		Helpers.perfect(scene.rhythm)
		check(notes.phase == "charge" and release.visible and release.instrument == scene.battle.party[actor].instrument, "Instrument %d holds its own charge through camera return" % actor)
		await create_timer(maxf(scene.focus.zoom_out_seconds, scene.focus.hud_fade_seconds) + 0.04).timeout
		check(scene.battle.enemy.hp == scene.battle.enemy.max_hp and scene.history.is_empty() and scene.battle.party[actor].mp == mp, "Instrument %d has no early damage, costs or history during windup" % actor)
		await create_timer(release.windup_seconds + 0.04).timeout
		check(notes.phase == "release" and release.phase == "travel" and scene.feedback.popups.is_empty(), "Instrument %d releases one attack without a separate early impact" % actor)
		check(scene.battle.enemy.hp == scene.battle.enemy.max_hp, "Instrument %d keeps HP unchanged while attack travels" % actor)
		if actor == 1:
			var progress: float = release.progress
			var shell = root.get_node("GameShell")
			shell.open_menu()
			await create_timer(0.15).timeout
			check(release.progress == progress and scene.battle.enemy.hp == scene.battle.enemy.max_hp, "Pause freezes the projectile and pending damage together")
			shell.resume_game(false)
		await create_timer(release.flight_seconds).timeout
		check(scene.history.size() == 1 and scene.battle.enemy.hp < scene.battle.enemy.max_hp and scene.battle.party[actor].mp == mp - action.cost, "Instrument %d applies damage and MP cost exactly once at arrival" % actor)
		check(release.phase == "impact" and scene.foe.flash > 0 and not scene.feedback.popups.is_empty(), "Instrument %d synchronizes musical impact, enemy flash and damage text" % actor)
		check(release.perfect and release.strength > 0, "Instrument %d perfect performance enhances the musical release" % actor)
	# Restart in flight must cancel both the visible attack and its pending rules callback.
	scene.restart()
	plan(scene, 0)
	Helpers.perfect(scene.rhythm)
	await create_timer(maxf(scene.focus.zoom_out_seconds, scene.focus.hud_fade_seconds) + release.windup_seconds + 0.05).timeout
	check(release.phase == "travel", "Cancellation test reaches a live projectile")
	scene.restart()
	await create_timer(0.7).timeout
	check(scene.history.is_empty() and scene.battle.enemy.hp == scene.battle.enemy.max_hp and scene.battle.party[0].mp == 24 and release.phase == "idle", "Restart in flight prevents stale damage, MP costs and impact visuals")
	# A failed phrase has no attack projectile or charge even though its turn is spent.
	plan(scene, 0)
	scene.rhythm.resolve_now()
	await create_timer(maxf(scene.focus.zoom_out_seconds, scene.focus.hud_fade_seconds) + 0.25).timeout
	check(release.phase == "idle" and scene.battle.enemy.hp == scene.battle.enemy.max_hp and scene.feedback.popups.any(func(popup): return popup.text == "MISS"), "A failed phrase shows MISS without launching charged energy")
	scene.restart()
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.2).timeout
	print("Charge and release: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
