extends SceneTree
const Rules = preload("res://combat/battle_state.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Save = preload("res://combat/battle_save.gd")
const Song = preload("res://combat/beatmaps/executioner_song.tres")
const Session = preload("res://rhythm/rhythm_session.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Mapping = preload("res://rhythm/circle_mapping.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Balance = preload("res://tests/encounter_balance_helpers.gd")
const MAP4 = "res://scenes/maps/overworld_map_4.tscn"
var checks := 0
var failures := 0
func _initialize():
	call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func rules_checks():
	var state := Rules.new()
	state.encounter_id = "executioner"
	state.reset()
	for actor in range(3):
		for action in state.actions(actor):
			check(state.is_action_unlocked(actor, action.id), "Final fight unlocks the full party kit")
	check(not state.joint_ready(), "Finale cannot be used without spending MP")
	for tick in range(5):
		state.turn_cursor = 0
		state.party[0].mp = 24
		state.apply_player(0, state.action_for(0, "rend"), -1, 0.0)
	check(state.joint_charge == 30 and state.joint_ready(), "Actual MP expenditure charges the joint meter even on misses")
	var data := Save.capture(state, [], [])
	check(Save.is_valid(data), "Joint meter can be saved")
	var restored := Rules.new()
	Save.restore(restored, data)
	check(restored.joint_charge == 30 and restored.joint_ready(), "Loading preserves the meter")
	state.party[2].hp = 0
	check(not state.can_use(0, state.action_for(0, "joint")), "All three heroes must be standing")
	state.party[2].hp = 148
	state.enemy.shield = 70
	var event := state.apply_player(0, state.action_for(0, "joint"), -1, 0.65)
	check(event.amount == 325 and state.enemy.shield == 0 and state.joint_charge == 0, "Partial finale scales damage, shatters barrier, and consumes charge")
	state.joint_charge = 30
	state.apply_player(0, state.action_for(0, "joint"), -1, 0.0)
	check(state.joint_charge == 0, "Failed finales cannot be repeated for free")
	state.joint_charge = 30
	state.apply_player(0, state.action_for(0, "joint"), -1, 1.0)
	check(state.enemy.stagger_turns == 1, "Perfect finale staggers")
	state.reset()
	state.party[1].hp = 40
	state.turn_cursor = 3
	state.round_number = 2
	event = state.apply_enemy()
	check(event.hits[0].target == 1 and event.hits[0].amount == 54, "Reaping pressures visibly vulnerable allies")
	state.reset()
	state.round_number = 5
	state.turn_cursor = 3
	state.party[0].shield = 30
	state.party[0].guard = true
	state.party[0].guard_strength = .75
	event = state.apply_enemy()
	check(event.hits[0].broken == 0 and state.party[0].hp == 180, "Guard preserves a shield against Chain Breaker")
	for accuracy in [.5, .65, .8, 1.0]:
		var result := Balance.simulate(accuracy, true, "executioner")
		print("Final balance ", accuracy, " ", result)
		check(result.outcome == "victory", "Final boss is winnable with resource use at %.0f%%" % (accuracy * 100))
func chart_checks():
	for mode in ["guitar", "piano", "timpani"]:
		for tier in ["simple", "standard", "advanced"]:
			var signatures := {}
			for phase in range(int(Song.loop_beats * 2) + 4):
				var window: Dictionary = Song.window(mode, phase * Song.seconds_per_beat() / 2, 8 if tier == "advanced" else 4, tier)
				check(not window.notes.is_empty() and scoreable(mode, window.notes, window.end_seconds + .3), "Every Bloodlust phase/tier is perfectly scoreable")
				signatures[str(window.notes)] = true
				if mode == "timpani":
					for i in range(1, window.notes.size()):
						check(window.notes[i].time - window.notes[i-1].time >= Mapping.MIN_INTERVAL_SECONDS - .00001, "Final circle streams stay readable")
			check(signatures.size() > 1, "Each difficulty varies over the track")
	for mode in ["guitar", "piano", "timpani"]:
		for phase in range(172):
			var window: Dictionary = Song.window(mode, phase * Song.seconds_per_beat() / 2, 4, "advanced", 6, 0, -1, true)
			check(scoreable(mode, window.notes, window.end_seconds + .3), "Every short joint challenge remains perfectly scoreable across the loop")

func scoreable(mode: String, notes: Array[Dictionary], finish: float) -> bool:
	var session := Session.new()
	session.setup(mode, notes)
	var held := 0
	var ends := [0.0, 0.0, 0.0, 0.0]
	for note in notes:
		for lane in range(4):
			if ends[lane] < note.time:
				held &= ~(1 << lane)
		session.advance(note.time, held)
		if mode == "timpani":
			session.click(note.time, Circles.COMBAT_AREA.position + note.position * Circles.COMBAT_AREA.size, Circles.COMBAT_AREA)
		else:
			var lane := 0
			while mode == "piano" and (1 << lane) != int(note.mask):
				lane += 1
			held |= int(note.mask)
			ends[lane] = note.time + note.duration
			session.press(note.time, lane, int(note.mask) if mode == "guitar" else held, note.direction)
	# Keep held notes down until every tail has resolved.
	session.advance(finish, 15)
	return session.is_complete() and is_equal_approx(session.accuracy(), 1.0)

func wait_for_scene(path: String) -> bool:
	for tick in range(60):
		if current_scene != null and current_scene.scene_file_path == path:
			await Helpers.settle(self)
			return true
		await process_frame
	return false

## Find an approach using the player's full collider against the authored terrain.
func exit_route(map: Node2D, exit: Area2D, bounds: Vector2i) -> Array[Vector2]:
	var player: CharacterBody2D = map.get_node("Warrior")
	var collider: CollisionShape2D = player.get_node("CollisionShape2D")
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var space := map.get_world_2d().direct_space_state
	var start := Vector2i(roundi(player.position.x / 8), roundi(player.position.y / 8))
	var frontier: Array[Vector2i] = [start]
	var parents := {start: start}
	var cursor := 0
	while cursor < frontier.size():
		var point := frontier[cursor]
		cursor += 1
		query.transform = Transform2D(0, Vector2(point) * 8 + collider.position)
		query.collide_with_bodies = false
		query.collide_with_areas = true
		if space.intersect_shape(query, 16).any(func(hit): return hit.collider == exit):
			var route: Array[Vector2] = [Vector2(point) * 8]
			while point != start:
				point = parents[point]
				route.push_front(Vector2(point) * 8)
			return route
		query.collide_with_bodies = true
		query.collide_with_areas = false
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = point + offset
			if parents.has(next) or next.x < 1 or next.y < 1 or next.x * 8 >= bounds.x or next.y * 8 >= bounds.y:
				continue
			query.transform = Transform2D(0, Vector2(next) * 8 + collider.position)
			if space.intersect_shape(query, 1).is_empty():
				parents[next] = point
				frontier.append(next)
	return []

func move_into_encounter(map: Node2D, start: Vector2) -> bool:
	map.get_node("Warrior").position = start
	await physics_frame
	Input.action_press("up")
	var entered := false
	for tick in range(45):
		await physics_frame
		if current_scene == null or current_scene != map:
			entered = true
			break
	Input.action_release("up")
	return entered and await wait_for_scene("res://scenes/combat.tscn")

func walk_exit(map: Node2D, route: Array[Vector2], destination: String) -> bool:
	if route.size() < 2:
		return false
	var player: CharacterBody2D = map.get_node("Warrior")
	# Begin on the final straight run, outside the trigger, then use actual movement input.
	var start := route.size() - 2
	var direction: Vector2 = (route.back() - route[start]).normalized()
	while start > 0 and start > route.size() - 7 and (route[start] - route[start - 1]).normalized() == direction:
		start -= 1
	player.position = route[start]
	await physics_frame
	var action := "right" if direction.x > 0 else ("left" if direction.x < 0 else ("down" if direction.y > 0 else "up"))
	Input.action_press(action)
	for tick in range(60):
		await physics_frame
		if current_scene == null or current_scene != map:
			break
	Input.action_release(action)
	return await wait_for_scene(destination)

func run():
	root.get_node("Story").enabled = false
	rules_checks()
	chart_checks()
	root.get_node("Tutorials").enabled = false
	var flow = root.get_node("EncounterFlow")
	flow.origin.clear()
	flow.defeated.clear()
	var map = load(MAP4).instantiate()
	root.add_child(map)
	current_scene = map
	await Helpers.settle(self)
	await physics_frame
	var route := exit_route(map, map.get_node("static_enemy_4"), Vector2i(832, 864))
	check(not route.is_empty(), "The final boss is physically reachable at the end of map four")
	check(await walk_exit(map, route, "res://scenes/combat.tscn"), "Walking into the trigger starts final combat")
	var scene = current_scene
	if scene.scene_file_path != "res://scenes/combat.tscn":
		quit(1)
		return
	check(scene.encounter_id == "executioner" and scene.audio.song == Song and scene.foe.sprite.hframes == 12, "Final combat selects Bloodlust and the custom sprite layout")
	scene.battle.joint_charge = 30
	scene._show_commands()
	check(scene.menu._entries[3].label == "Joint Finale" and scene.menu._entries[3].enabled, "Rowan's main menu offers the charged finale")
	var modes: Array[String] = []
	var tiers: Array[String] = []
	var segment_beats: Array[int] = []
	var handoff_hud: Array[float] = []
	scene.rhythm.completed.connect(func(_result): modes.append(scene.rhythm.instrument))
	scene.rhythm.completed.connect(func(_result): tiers.append(scene.rhythm.profile.key); segment_beats.append(scene.rhythm.profile.beats); handoff_hud.append(scene.hud.modulate.a))
	scene.choose_action(6)
	scene.choose_action(0)
	scene.choose_action(0)
	for tick in range(1600):
		if scene.phase == "select" and scene.battle.round_number == 2:
			break
		if scene.rhythm.active:
			Helpers.perfect(scene.rhythm)
		await create_timer(.02).timeout
	check(modes.size() >= 3 and modes.slice(0, 3) == ["guitar", "piano", "timpani"], "The joint attack actually plays all three advanced rhythm games in order")
	check(tiers.size() >= 3 and tiers.slice(0, 3).all(func(tier): return tier == "advanced"), "All three joint segments use the hardest difficulty")
	check(segment_beats.slice(0, 3) == [4, 4, 4], "Joint segments are four beats each")
	check(handoff_hud[0] == 0 and handoff_hud[1] == 0, "Joint handoffs keep the HUD hidden without returning to battle")
	check(scene.history.any(func(line): return line.begins_with("Joint Finale")), "Three performances resolve as one joint hit")
	check(scene.battle.joint_charge == 0, "The live attack spends its meter once")
	scene.battle.round_number = 3
	for actor in range(3):
		scene.choose_action(3)
	check(await Helpers.finish_round(scene) and scene.battle.enemy.charging, "Death Warrant telegraphs the live final attack")
	var health_before: Array = scene.battle.party.map(func(hero): return hero.hp)
	for actor in range(3):
		scene.choose_action(3)
	check(await Helpers.finish_round(scene), "Final Sentence and its heavy VFX complete through the battle queue")
	check(not scene.battle.enemy.charging and scene.battle.party.map(func(hero): return hero.hp) == health_before, "Perfect party Guard counters the execution while clearing its charge")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(scene.make_save()))
	check(scene.valid_save(snapshot) and snapshot.return_context.encounter == "static_enemy_4", "Final saves retain the map-four return marker")
	check(snapshot.return_context.scene == MAP4, "Final saves identify the fourth map")
	var legacy: Dictionary = snapshot.duplicate(true)
	legacy.return_context.scene = "res://scenes/maps/overworld_map_3.tscn"
	check(scene.valid_save(legacy), "Older temporary map-three final-boss saves remain readable")
	scene.restart()
	check(scene.encounter_id == "executioner" and scene.battle.joint_charge == 0 and scene.battle.party.size() == 3, "Retry resets charge while keeping the final boss and full party")
	scene.restore_save(snapshot)
	scene.audio.music.seek(Song.loop_seconds() - .6)
	await create_timer(.2).timeout
	var before_loop: float = scene.audio.song_time()
	await create_timer(.7).timeout
	check(scene.audio._loops >= 1 and absf(scene.audio.song_time() - before_loop - .7) < .12, "Bloodlust's native MP3 loop keeps the music clock continuous")
	scene.victory_return_delay = .1
	scene.battle.enemy.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	check(await wait_for_scene(MAP4), "Final victory returns to map four")
	check(not current_scene.has_node("static_enemy_3") and not current_scene.has_node("static_enemy_4"), "The final boss stays cleared on map four")
	current_scene.queue_free()
	await create_timer(.25).timeout
	print("Final encounter: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
