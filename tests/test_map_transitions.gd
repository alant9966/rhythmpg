extends SceneTree
## Exercise authored exits, real player movement into fights, and victory/defeat on production maps.
const Helpers = preload("res://tests/combat_test_helpers.gd")
const MAP1 := "res://scenes/maps/overworld_map_1.tscn"
const MAP2 := "res://scenes/maps/overworld_map_2.tscn"
const MAP3 := "res://scenes/maps/overworld_map_3.tscn"
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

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

func run() -> void:
	root.get_node("Story").enabled = false
	# Use the player-facing parties and balance; only suppress click-away lessons for this test.
	root.get_node("Tutorials").enabled = false
	var flow = root.get_node("EncounterFlow")
	var shell = root.get_node("GameShell")
	flow.origin.clear()
	flow.pending_return.clear()
	flow.defeated.clear()
	for path in [MAP1, MAP2, MAP3]:
		check(ResourceLoader.load(path) is PackedScene, path + " parses after the merge")
	var map = load(MAP1).instantiate()
	root.add_child(map)
	current_scene = map
	await Helpers.settle(self)
	map.get_node("go_to_world_2").body_entered.emit(map.get_node("Warrior"))
	check(not flow.transition_pending and current_scene == map, "The Warden must be defeated before leaving map one")
	var npc := CharacterBody2D.new()
	map.add_child(npc)
	map.get_node("static_enemy_1").body_entered.emit(npc)
	map.get_node("go_to_world_2").body_entered.emit(npc)
	check(not flow.transition_pending and not map.get_node("static_enemy_1")._entering_combat, "Unrelated characters cannot start combat or change maps")
	npc.queue_free()
	check(await move_into_encounter(map, Vector2(704, 510)), "Walking into the Warden starts exactly one encounter")
	var battle = current_scene
	if battle == null or battle.scene_file_path != "res://scenes/combat.tscn":
		quit(1)
		return
	check(battle.encounter_id == "warden" and battle.battle.party.size() == 1, "Map one preserves its tutorial encounter and solo party")
	for hero in battle.battle.party:
		hero.hp = 0
	battle.battle._check_outcome()
	battle._show_outcome()
	flow.return_after_victory()
	await create_timer(0.15).timeout
	check(current_scene == battle and battle.phase == "defeat" and not flow.is_defeated(MAP1, NodePath("static_enemy_1")), "Party defeat stays in combat and never clears the map encounter")
	battle.restart()
	check(battle.phase == "select" and battle.battle.party.all(func(hero): return hero.hp > 0), "Retry restores the same encounter after a defeat")
	var return_position: Vector2 = flow.origin.position
	battle.victory_return_delay = 0.05
	battle.battle.enemy.hp = 0
	battle.battle._check_outcome()
	battle._show_outcome()
	check(await wait_for_scene(MAP1), "Warden victory returns to map one")
	map = current_scene
	check(not map.has_node("static_enemy_1") and map.get_node("Warrior").position.is_equal_approx(return_position), "Victory removes the boss and restores the player position")
	check(map.get_node("OverworldMusic").playing and shell.current_scene() == map, "Exploration music and pause ownership return with the map")
	await physics_frame
	var route := exit_route(map, map.get_node("go_to_world_2"), Vector2i(960, 640))
	check(not route.is_empty(), "Map one's exit is physically reachable with the player collider")
	check(await walk_exit(map, route, MAP2), "Walking through map one's exit loads map two")
	map = current_scene
	if map == null or map.scene_file_path != MAP2:
		quit(1)
		return
	check(not flow.transition_pending and flow.origin.is_empty(), "Map travel clears transition locks and stale combat origins")
	map.get_node("go_to_world_3").body_entered.emit(map.get_node("Warrior"))
	check(not flow.transition_pending, "Vesper cannot be bypassed through map two's exit")
	# Simulate both old overlapping signals in either order; combat must win every time.
	map.get_node("static_enemy_2").body_entered.emit(map.get_node("Warrior"))
	map.get_node("go_to_world_3").body_entered.emit(map.get_node("Warrior"))
	map.get_node("static_enemy_2").body_entered.emit(map.get_node("Warrior"))
	check(flow.transition_pending and flow.pending_encounter_id == "witch", "Duplicate encounter and exit signals share a single pending transition")
	check(await wait_for_scene("res://scenes/combat.tscn"), "The overlap resolves to combat rather than skipping to map three")
	battle = current_scene
	check(battle.encounter_id == "witch" and battle.battle.party.size() == 2, "Map two selects Vesper and the correct progression stage")
	# Restore a real approach point for the return; the portal must not immediately consume it.
	flow.origin.position = Vector2(311, 460)
	battle.victory_return_delay = 0.05
	battle.battle.enemy.hp = 0
	battle.battle._check_outcome()
	battle._show_outcome()
	check(await wait_for_scene(MAP2), "Vesper victory returns to map two")
	await create_timer(0.15).timeout
	map = current_scene
	check(map.scene_file_path == MAP2 and not map.has_node("static_enemy_2"), "The defeated boss stays gone without an automatic map-three jump")
	await physics_frame
	route = exit_route(map, map.get_node("go_to_world_3"), Vector2i(576, 752))
	check(not route.is_empty(), "Map two's relocated exit is reachable after the fight")
	shell.open_menu()
	check(not flow.travel(map.get_node("Warrior"), MAP3, NodePath("static_enemy_2")), "Map changes respect global pause")
	shell.resume_game(false)
	check(await walk_exit(map, route, MAP3), "Walking through map two's exit loads the new third map")
	map = current_scene
	if map == null or map.scene_file_path != MAP3:
		quit(1)
		return
	check(shell.current_scene() == map and map.get_node("OverworldMusic").playing and not flow.transition_pending, "Map three registers with exploration flow and starts its music")
	check(not flow.travel(map.get_node("Warrior"), "res://scenes/maps/overworld_map_4.tscn", NodePath("static_enemy_3")), "Aurel must be defeated before entering map four")
	var position_before: Vector2 = map.get_node("Warrior").position
	Input.action_press("right")
	for tick in range(8):
		await physics_frame
	Input.action_release("right")
	check(map.get_node("Warrior").position.distance_to(position_before) > 2, "The player can move after arriving in map three")
	await physics_frame
	route = exit_route(map, map.get_node("static_enemy_3"), Vector2i(560, 864))
	check(not route.is_empty(), "The third boss is reachable from the entrance using the full player collider")
	check(await walk_exit(map, route, "res://scenes/combat.tscn"), "Walking to the end of map three starts Aurel's encounter")
	battle = current_scene
	if battle == null or battle.scene_file_path != "res://scenes/combat.tscn":
		quit(1)
		return
	check(battle.encounter_id == "king" and battle.battle.party.size() == 3, "Map three selects Aurel with all three heroes")
	check(battle.foe.sprite.texture.resource_path.ends_with("Monster_7 RTP Style SV Battler.png"), "The third enemy uses the requested spritesheet")
	check(battle.audio.song.resource_path.ends_with("king_song.tres") and battle.audio.music.stream.loop, "Insidia and its charts use native looping")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(battle.make_save()))
	check(battle.valid_save(snapshot) and snapshot.return_context.scene == MAP3, "Third-encounter saves include a valid map-three return")
	flow.origin.clear()
	battle.restore_save(snapshot)
	check(flow.origin.scene == MAP3, "Loading restores the third map origin")
	for hero in battle.battle.party:
		hero.hp = 0
	battle.battle._check_outcome()
	battle._show_outcome()
	check(not flow.is_defeated(MAP3, NodePath("static_enemy_3")), "Losing never clears the third encounter")
	battle.restart()
	check(battle.battle.party.size() == 3 and battle.encounter_id == "king", "Retry keeps the third encounter and unlocks")
	battle.victory_return_delay = 0.25
	battle.battle.enemy.hp = 0
	battle.battle._check_outcome()
	battle._show_outcome()
	check(await wait_for_scene(MAP3), "Aurel victory returns to map three")
	map = current_scene
	check(flow.is_defeated(MAP3, NodePath("static_enemy_3")) and not map.has_node("static_enemy_3"), "The defeated king stays gone on return")
	route = exit_route(map, map.get_node("go_to_world_4"), Vector2i(560, 864))
	check(not route.is_empty(), "Map three's final-area exit is reachable after Aurel")
	check(await walk_exit(map, route, "res://scenes/maps/overworld_map_4.tscn"), "The unlocked exit leads to the authored fourth map")
	map = current_scene
	check(map.has_node("static_enemy_4") and map.get_node("OverworldMusic").playing and not flow.transition_pending, "Map four registers its boss, music, and encounter flow")
	map.queue_free()
	await Helpers.settle(self)
	# Re-enter earlier maps: cleared bosses cannot respawn or retrigger on scene reload.
	for path in [MAP1, MAP2, MAP3]:
		map = load(path).instantiate()
		root.add_child(map)
		current_scene = map
		await Helpers.settle(self)
		check(not map.has_node("static_enemy_%d" % ([MAP1, MAP2, MAP3].find(path) + 1)), "Reloading " + path + " preserves its cleared encounter")
		map.queue_free()
		await Helpers.settle(self)
	# Allow the audio mixer to release the last stopped exploration playback.
	await create_timer(0.2).timeout
	print("Map transitions: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
