extends SceneTree
const Rules = preload("res://combat/battle_state.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Save = preload("res://combat/battle_save.gd")
const Song = preload("res://combat/beatmaps/witch_song.tres")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Mapping = preload("res://rhythm/circle_mapping.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
const Balance = preload("res://tests/encounter_balance_helpers.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func witch(round_number: int = 1) -> BattleState:
	var state := Rules.new()
	state.encounter_id = "witch"
	state.reset()
	state.round_number = round_number
	state.turn_cursor = state.party.size()
	return state

func rules_checks() -> void:
	var state := witch()
	var warden_moves: Array = Enemy.encounter.rotation.map(func(move): return move.id)
	check(Enemy.witch.rotation.all(func(move): return move.id not in warden_moves), "Vesper shares no move IDs with the Warden")
	check(state.enemy.name == "Vesper, Thorn Witch" and state.enemy.max_hp == 1450, "Second encounter uses its own stats and identity")
	check(state.intent().target == 0, "Hexing Glance targets the healthiest ally")
	var event := state.apply_enemy()
	check(state.party[0].hex == 28 and event.hits[0].hexed == 28, "Glance applies an explicit Thorn Hex")
	state = witch()
	state.party[0].shield = 100
	state.apply_enemy()
	check(state.party[0].hex == 0, "Full shielding prevents the mark")
	state = witch()
	state.party[0].guard = true
	state.party[0].guard_strength = 1.0
	state.apply_enemy()
	check(state.party[0].hex == 0, "Perfect Guard prevents the mark")
	state = witch(4)
	state.party[0].hex = 28
	event = state.apply_enemy()
	check(event.hits[0].amount == 58 and state.party[0].hex == 0 and event.hits.size() == 3, "Reckoning bursts marked allies and consumes each hex")
	state = witch(4)
	state.party[0].hex = 28
	state.party[0].guard = true
	state.party[0].guard_strength = 1.0
	event = state.apply_enemy()
	check(event.hits[0].amount == 0 and state.party[0].hex == 0, "A blocked burst still consumes the mark")
	state = witch()
	state.party[0].hex = 28
	state.turn_cursor = 1
	state.apply_player(1, state.actions(1)[2], 0, 0)
	check(state.party[0].hex == 28, "A failed heal cannot cleanse a hex")
	state.apply_player(1, state.actions(1)[2], 0, 0.5)
	check(state.party[0].hex == 0, "Successful partial healing cleanses a hex")
	state.party[0].hex = 28
	state.turn_cursor = 0
	state.apply_player(0, state.actions(0)[4], 0, 0)
	check(state.party[0].hex == 0 and state.tonics == 1, "HP potions cleanse marks through the existing item flow")
	state = witch(2)
	state.enemy.hp = 1000
	state.party[1].hp = 5
	event = state.apply_enemy()
	check(event.healed == 4 and state.enemy.hp == 1004, "Fang heals from actual HP stolen, without overkill credit")
	state = witch(2)
	state.enemy.hp = 1000
	state.party[1].hp = 5
	state.party[1].shield = 100
	event = state.apply_enemy()
	check(event.healed == 0 and state.enemy.hp == 1000, "Full shielding denies lifesteal")
	state = witch(5)
	state.enemy.hp = 1000
	state.enemy.burn = 18
	state.enemy.burn_turns = 2
	event = state.apply_enemy()
	check(event.burn == 18 and event.healed == 90 and state.enemy.hp == 1072 and state.enemy.burn_turns == 0, "Nightbloom resolves existing burn before recovery and cleansing")
	state = witch(5)
	state.enemy.hp = 1000
	state.enemy.stagger_turns = 1
	event = state.apply_enemy()
	check(event.staggered and state.enemy.hp == 1000, "Stagger delays Vesper's recovery")
	state = witch()
	state.turn_cursor = 0
	state.party[0].hex = 28
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Save.capture(state, [], [])))
	check(Save.is_valid(saved), "Second-boss saves round-trip through JSON")
	var restored := Rules.new()
	Save.restore(restored, saved)
	check(restored.encounter_id == "witch" and restored.party[0].hex == 28, "Restoration preserves encounter identity and hex state")
	saved.encounter_id = "unknown"
	check(not Save.is_valid(saved), "Unknown encounter IDs are rejected")
	var strategic := Balance.simulate(0.8, true, "witch")
	print("Vesper 80% strategic balance: ", strategic)
	check(strategic.outcome == "victory", "A strategic player can win the second fight at 80% accuracy")

func chart_checks() -> void:
	check(absf(Song.loop_seconds() - 112 * 60.0 / 90) < 0.01, "Leviathan matches the 90 BPM / 112 beat mapping grid")
	for song in [Song, preload("res://combat/beatmaps/warden_song.tres")]:
		for mode in ["guitar", "piano", "timpani"]:
			for tier in ["simple", "standard", "advanced"]:
				for step in range(int(song.loop_beats * 2) + 4):
					var origin: float = step * song.seconds_per_beat() * 0.5
					var window: Dictionary = song.window(mode, origin, 8 if tier == "advanced" else 4, tier)
					var valid: bool = not window.notes.is_empty()
					for i in range(window.notes.size()):
						var note: Dictionary = window.notes[i]
						valid = valid and note.time >= window.lead_seconds - 0.00001 and note.time + note.duration < window.end_seconds
						if mode == "timpani" and i > 0:
							var previous: Dictionary = window.notes[i - 1]
							valid = valid and note.time - previous.time >= Mapping.MIN_INTERVAL_SECONDS - 0.00001
							valid = valid and ((note.position - previous.position) * Circles.COMBAT_AREA.size).length() <= Mapping.MAX_JUMP_PIXELS + 0.00001
					check(valid, "%s %s %s phase %d is playable and follows relaxed circle limits" % [song.resource_path, mode, tier, step])

## Check authored terrain with the real player collider, rather than teleport-only access.
func boss_is_reachable(map: Node2D) -> bool:
	var player: CharacterBody2D = map.get_node("Warrior")
	var collider: CollisionShape2D = player.get_node("CollisionShape2D")
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var space := map.get_world_2d().direct_space_state
	var start := Vector2i(roundi(player.position.x / 8), roundi(player.position.y / 8))
	var target := Vector2i(66, 37)
	var frontier: Array[Vector2i] = [start]
	var visited := {start: true}
	var cursor := 0
	while cursor < frontier.size():
		var point := frontier[cursor]
		cursor += 1
		if point == target:
			return true
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = point + offset
			if visited.has(next) or next.x < 1 or next.x >= 72 or next.y < 1 or next.y >= 94:
				continue
			visited[next] = true
			query.transform = Transform2D(0, Vector2(next) * 8 + collider.position)
			if space.intersect_shape(query, 1).is_empty():
				frontier.append(next)
	var nearest: Vector2i = frontier[0]
	var highest: Vector2i = frontier[0]
	for point in frontier:
		if point.distance_squared_to(target) < nearest.distance_squared_to(target):
			nearest = point
		if point.y < highest.y or (point.y == highest.y and point.x > highest.x):
			highest = point
	print("Reachability: ", frontier.size(), " cells; nearest approach ", Vector2(nearest) * 8, "; highest passage ", Vector2(highest) * 8)
	return false

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	rules_checks()
	chart_checks()
	var flow = root.get_node("EncounterFlow")
	flow.origin.clear()
	flow.defeated.clear()
	var map = load("res://scenes/maps/overworld_map_2.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	await Helpers.settle(self)
	await physics_frame
	check(boss_is_reachable(map), "The boss approach is reachable from map two's entrance with the player collider")
	check(map.get_node("static_enemy_2").encounter_id == "witch", "Map two authors the second encounter at its far end")
	# Enter through real Area2D overlap from the approach below the boss.
	map.get_node("Warrior").position = map.get_node("static_enemy_2/start_encounter").global_position + Vector2(0, 28)
	await create_timer(0.2).timeout
	var scene = current_scene
	check(scene.scene_file_path == "res://scenes/combat.tscn" and scene.encounter_id == "witch", "Map-two overlap enters the shared combat scene with Vesper")
	if scene.scene_file_path != "res://scenes/combat.tscn":
		quit(1)
		return
	check(scene.foe.sprite.texture.resource_path.ends_with("Monster_6 SV Battler.png"), "Battle actor uses the requested Monster_6 sheet")
	check(scene.get_node("HUD/TurnOrder/Warden/Mask/Portrait").texture.atlas == scene.foe.sprite.texture, "Turn-order portrait matches Vesper")
	check(scene.audio.song == Song and scene.audio.music.stream is AudioStreamMP3 and scene.audio.music.stream.loop, "Leviathan uses native MP3 looping and its matching charts")
	check(scene.rhythm.audio.voices.all(func(voice): return voice.volume_db == -21), "Hit samples are 9 dB quieter")
	scene.restart()
	check(scene.battle.encounter_id == "witch" and scene.audio.song == Song, "Restart retains the correct enemy and music")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(scene.make_save()))
	check(scene.valid_save(snapshot) and snapshot.return_context.scene.ends_with("overworld_map_2.tscn"), "Save records the second map return context")
	flow.origin.clear()
	scene.restore_save(snapshot)
	check(flow.origin.scene.ends_with("overworld_map_2.tscn"), "Loading restores the correct return map even without prior session state")
	var legacy: Dictionary = Save.capture(Rules.new(), [], [])
	legacy.erase("encounter_id")
	legacy.enemy.erase("encounter_id")
	for hero in legacy.party:
		hero.erase("hex")
	scene.restore_save(legacy)
	check(scene.encounter_id == "warden" and flow.origin.is_empty(), "Legacy Warden saves do not reuse Vesper's return map")
	scene.restore_save(snapshot)
	check(scene.encounter_id == "witch" and scene.audio.song == Song, "Switching back to a second-boss save restores its scene data and music")
	var shell = root.get_node("GameShell")
	scene._open_lab()
	await Helpers.settle(self)
	check(current_scene.scene_file_path.ends_with("rhythm_lab.tscn"), "Second fight can open Rhythm Lab")
	shell.return_from_rhythm_lab()
	await Helpers.settle(self)
	scene = current_scene
	check(scene.encounter_id == "witch" and scene.audio.song == Song, "Returning from practice retains Vesper and Leviathan")
	for actor in range(3):
		scene.choose_action(0)
	check(await Helpers.finish_round(scene), "The shared action queue completes a real second-boss round")
	check(scene.battle.party[0].hex == 28 and scene.history.any(func(line): return line.begins_with("Hexing Glance")), "Hexing Glance resolves through the actual spell animation and status UI")
	scene.battle.round_number = 5
	scene.battle.enemy.hp = 1000
	scene.battle.enemy.burn = 18
	scene.battle.enemy.burn_turns = 2
	for actor in range(3):
		scene.choose_action(3)
	check(await Helpers.finish_round(scene), "Nightbloom completes through the shared turn and presentation flow")
	check(scene.battle.enemy.hp == 1072 and scene.battle.enemy.burn_turns == 0, "Nightbloom's displayed recovery matches its resolved rules")
	# Run one live song-backed performance; the music must remain uninterrupted.
	var result: Array[Dictionary] = []
	scene.rhythm.completed.connect(func(value): result.append(value))
	scene.rhythm.start("timpani", "Leviathan circle test", 1, "", "advanced")
	var duration: float = 2 + scene.rhythm.end_seconds + 0.4
	await create_timer(duration).timeout
	check(result.size() == 1 and result[0].missed == result[0].note_count and scene.audio.music.playing, "Live Leviathan timing completes a relaxed circle window")
	# Seek only while no performance is active, then exercise the real MP3 loop seam.
	scene.audio.music.seek(Song.loop_seconds() - 0.6)
	await create_timer(0.2).timeout
	var before_loop: float = scene.audio.song_time()
	await create_timer(0.7).timeout
	check(scene.audio._loops >= 1 and absf(scene.audio.song_time() - before_loop - 0.7) < 0.12, "Native MP3 looping preserves the unwrapped music clock")
	scene.victory_return_delay = 0.1
	scene.battle.enemy.hp = 0
	scene.battle._check_outcome()
	scene._show_outcome()
	await create_timer(0.3).timeout
	map = current_scene
	check(map.scene_file_path.ends_with("overworld_map_2.tscn") and not map.has_node("static_enemy_2"), "Victory returns to map two and permanently clears its trigger for the session")
	map.queue_free()
	await create_timer(0.25).timeout
	print("Second encounter: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
