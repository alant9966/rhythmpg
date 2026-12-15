extends SceneTree
const Rules = preload("res://combat/battle_state.gd")
const Save = preload("res://combat/battle_save.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	# The codec can restore and migrate state without constructing a scene tree.
	var state: BattleState = Rules.new()
	state.party[0].hp = 77
	state.change_speed(state.enemy, "slow", 3)
	var history: Array[String] = ["Earlier action"]
	var scores: Array[float] = [0.7]
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(Save.capture(state, history, scores)))
	check(Save.is_valid(snapshot), "Save codec validates a JSON round-trip independently")
	state.reset()
	Save.restore(state, snapshot)
	check(state.party[0].hp == 77 and state.effective_speed(3) == 10, "Save codec restores HP and speed state without UI")
	var invalid := snapshot.duplicate(true)
	invalid.party[0].hp = -1
	Save.restore(state, invalid)
	check(state.party[0].hp == 77, "Invalid codec restore does not mutate existing state")
	# Cancel a node-owned animation while another owner is awaiting its completion.
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var event: Dictionary = scene.battle.apply_player(0, scene.battle.actions(0)[0], -1, 1.0)
	var hp_after_rules: int = scene.battle.enemy.hp
	var completed: Array[bool] = []
	var presentation_run := func():
		await scene.presentation.play_player(0, scene.battle.actions(0)[0], -1, event, scene.battle)
		completed.append(true)
	presentation_run.call()
	await create_timer(0.04).timeout
	scene.presentation.cancel()
	scene.roster.reset_positions()
	await create_timer(0.3).timeout
	check(completed == [true], "Cancelled presentation releases its awaiting caller")
	check(scene.effects.get_child_count() == 0 and scene.feedback.popups.is_empty(), "Cancelled windup cannot spawn late effects or popups")
	check(scene.battle.enemy.hp == hp_after_rules, "Presentation does not mutate combat damage")
	# Restart after impact, during the return movement, must invalidate all old work.
	scene.restart()
	scene.choose_action(0)
	scene.choose_action(0)
	scene.choose_action(0)
	Helpers.perfect(scene.rhythm)
	await create_timer(scene.focus.zoom_out_seconds + scene.focus.hud_fade_seconds + scene.performance_notes.release_effect.windup_seconds + scene.performance_notes.release_effect.flight_seconds + 0.05).timeout
	check(scene.history.size() == 1 and not scene.feedback.popups.is_empty(), "Attack reaches visible impact before cancellation")
	scene.restart()
	await create_timer(0.8).timeout
	check(scene.phase == "select" and scene.history.is_empty() and scene.battle.enemy.hp == scene.battle.enemy.max_hp, "Restart prevents old presentation from handing off another turn")
	check(scene.heroes[0].position == scene.heroes[0].ground and scene.effects.get_child_count() == 0 and scene.feedback.popups.is_empty(), "Restart clears effect sprites and floating text")
	scene.audio.music.stop()
	scene.rhythm.cancel()
	scene.queue_free()
	await create_timer(0.1).timeout
	print("Component checks: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)
