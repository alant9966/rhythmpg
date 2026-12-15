extends SceneTree
const Rules = preload("res://combat/battle_state.gd")
const Effects = preload("res://combat/rhythm_statuses.gd")
const Content = preload("res://combat/battle_menu_content.gd")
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
	root.get_node("Tutorials").enabled = false
	var state := Rules.new()
	state.encounter_id = "executioner"
	state.reset()
	Effects.apply(state.party[0], "clarity", 1)
	Effects.apply(state.party[1], "tone_deaf", 2)
	state.turn_cursor = 1
	var event := state.apply_player(1, state.action_for(1, "heal"), 1, .8)
	var changes: Array = event.get("rhythm_changes", [])
	check(changes.any(func(entry): return entry.actor == 1 and entry.id == "clarity" and entry.remaining == 2), "Healing announces the actual recipient's protection")
	check(changes.any(func(entry): return entry.actor == 1 and entry.id == "tone_deaf" and entry.removed), "Cleansing emits a removal notice")
	check(changes.all(func(entry): return entry.actor == 1), "An ally's existing Clarity is not falsely announced")
	Effects.apply(state.party[1], "adagio", 2)
	var profile := Effects.profile(state.party[1])
	check(profile.effects.size() == 2 and profile.effects[0].summary.contains("20%") and profile.effects[0].remaining == 2, "The active panel includes concrete modifiers and performance counters")
	var badge = load("res://scenes/components/status_icon.tscn").instantiate()
	root.add_child(badge)
	badge.show_entry(preload("res://combat/battle_statuses.gd").entries(state.party[1])[0])
	check(badge.code_label.text == "AD" and not badge.image.visible, "Music badges show a foreground abbreviation, separate from their duration")
	badge.queue_free()
	var enemy_state := Rules.new()
	enemy_state.encounter_id = "executioner"
	enemy_state.reset()
	Effects.apply(enemy_state.party[0], "presto", 3)
	var hit := preload("res://combat/battle_enemy.gd")._hit(enemy_state, 0, preload("res://combat/enemy_moves/exec_chain.tres"))
	check(hit.rhythm_remaining == 3, "Refreshing a debuff announces the actual retained duration")
	var scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "executioner"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var enemy = scene.get_node("Battlefield/Actors/Warden")
	check(is_equal_approx(enemy.executioner_speed, .65), "Executioner's custom sheet is slowed")
	scene.feedback.show_status("Lyra", "tone_deaf", 0, true)
	scene.feedback.show_status("Lyra", "clarity", 2)
	check(scene.feedback.notices.size() == 1 and scene.feedback.notices[0].title.contains("Clarity") and scene.feedback.notices[0].detail.contains("2 performances"), "Cleanse and protection combine into one readable named notice")
	scene.feedback.show_popup("168", Vector2(300, 300), Color.WHITE)
	scene.feedback.show_popup("PERFECT", Vector2(300, 300), Color.WHITE)
	check(scene.feedback.popups[0].position.y - scene.feedback.popups[1].position.y >= 36, "Numeric and secondary text have separate baselines")
	var panel = load("res://scenes/components/battle_menu_details.tscn").instantiate()
	root.add_child(panel)
	var entries: Array = [Content.stats(state, 0), Content.skill(state, 0, {"id": "joint"})]
	for actor in range(state.party.size()):
		for action in state.actions(actor):
			entries.append(Content.item(state, action) if action.id in ["tonic", "ether"] else Content.skill(state, actor, action))
		for piece in Content.equipment(actor): entries.append(Content.equipment_details(piece))
	for entry in entries:
		panel.show_entry(entry)
		await Helpers.settle(self)
		check(panel.summary.get_content_height() <= panel.summary.size.y + 1, "Description fits without clipping: " + entry.title)
		check(not panel.metadata.text.is_empty(), "Description has a concise category line: " + entry.title)
	panel.queue_free()
	scene.feedback.clear()
	check(scene.feedback.notices.is_empty() and scene.feedback.popups.is_empty(), "Restart cleanup removes status and damage text")
	scene.queue_free()
	await Helpers.settle(self)
	scene = load("res://scenes/combat.tscn").instantiate()
	scene.encounter_id = "king"
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	check(scene.get_node("Battlefield/Actors/Warden/AnimationPlayer").speed_scale == 1.0, "Aurel uses normal combat animation speed")
	for pair in [["3", 5.0], ["4", 3.0]]:
		var map_enemy = load("res://scenes/enemies/static_enemy_%s.tscn" % pair[0]).instantiate()
		var sprite: AnimatedSprite2D = map_enemy.get_node("AnimatedSprite2D")
		check(sprite.sprite_frames.get_animation_speed(sprite.animation) == pair[1], "Map enemy %s uses the intended animation speed" % pair[0])
		map_enemy.free()
	scene.queue_free()
	await create_timer(.2).timeout
	print("Combat readability: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
