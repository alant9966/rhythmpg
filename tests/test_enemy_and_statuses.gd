extends SceneTree
## Verify enemy counterplay, status lifetimes, authored icons, and sample fight balance.
const Rules = preload("res://combat/battle_state.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Statuses = preload("res://combat/battle_statuses.gd")
const Save = preload("res://combat/battle_save.gd")
const Strum = preload("res://rhythm/strum_visuals.gd")
const Balance = preload("res://tests/encounter_balance_helpers.gd")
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

func enemy_state(round_number: int) -> BattleState:
	var state := Rules.new()
	state.round_number = round_number
	state.turn_cursor = state.party.size()
	return state

func status_ids(entity: Dictionary, enemy: bool = false) -> Array[String]:
	var ids: Array[String] = []
	for entry in Statuses.entries(entity, enemy):
		ids.append(entry.id)
	return ids

func check_rules() -> void:
	var state := enemy_state(1)
	check(state.enemy.hp == 1200 and state.enemy.attack == 55, "The encounter uses its edited HP and attack balance")
	var moves := {}
	for round_number in range(1, 9):
		state.round_number = round_number
		moves[state.intent().id] = true
	state.enemy.charging = true
	moves[state.intent().id] = true
	check(moves.size() == 7, "The Warden has seven distinct moves including its charged attack")
	var before: Dictionary = state.enemy.duplicate(true)
	state.intent()
	check(state.enemy == before, "Reading the next move changes no enemy state")

	state = enemy_state(2)
	check(state.intent().target == 1, "Siphoning Aria selects the highest-MP living ally")
	var event := state.apply_enemy()
	check(event.hits[0].drained == 6 and state.party[1].mp == 26, "An unblocked Siphon drains six MP")
	state = enemy_state(2)
	state.party[1].shield = 51
	event = state.apply_enemy()
	check(event.hits[0].amount == 0 and event.hits[0].drained == 0 and state.party[1].mp == 32, "A full shield blocks the mana drain")
	state = enemy_state(3)
	for hero in state.party:
		hero.shield = 51
	event = state.apply_enemy()
	check(event.hits.size() == 3 and state.party.all(func(hero: Dictionary): return hero.slow == 0), "Shielding an entire wave also prevents its slow")

	state = enemy_state(4)
	event = state.apply_enemy()
	check(event.hits.is_empty() and event.barrier == 120 and state.enemy.shield == 120, "Ironbark creates a barrier instead of dealing damage")
	state.turn_cursor = 0
	event = state.apply_player(0, state.actions(0)[0], -1, 0.5)
	check(event.amount == 0 and event.absorbed == 36 and state.enemy.shield == 84 and state.enemy.hp == 1200, "Direct damage reduces the barrier before HP")
	event = state.apply_player(0, state.actions(0)[1], -1, 1)
	check(event.amount == 28 and state.enemy.shield == 0 and state.enemy.slow == 4 and state.enemy.exposed > 0, "Rending breaks through the remaining barrier and still applies its effects")
	state = enemy_state(4)
	state.enemy.shield = 120
	state.enemy.burn = 18
	state.enemy.burn_turns = 2
	state.apply_enemy()
	check(state.enemy.hp == 1182 and state.enemy.shield == 120, "Lingering burn bypasses Ironbark")

	state = enemy_state(5)
	event = state.apply_enemy()
	check(event.charging and event.hits.is_empty() and state.enemy.charging, "Gathering Storm gives a full action of warning")
	check(state.intent().id == "cataclysm" and "charge" in status_ids(state.enemy, true), "The stored charge is shown and forces the next unstaggered move")
	state.enemy.stagger_turns = 1
	event = state.apply_enemy()
	check(event.staggered and state.enemy.charging, "Stagger delays the charged move without silently removing it")
	for actor in range(state.party.size()):
		state.turn_cursor = actor
		state.apply_player(actor, state.actions(actor)[3], -1, 1)
	state.turn_cursor = state.party.size()
	event = state.apply_enemy()
	check(event.name == "Cataclysm" and event.hits.all(func(hit: Dictionary): return hit.amount == 0) and not state.enemy.charging, "Perfect party Guards block Cataclysm and consume its charge")

	state = enemy_state(6)
	state.party[1].hp = 30
	state.party[1].shield = 60
	event = state.apply_enemy()
	check(event.hits[0].target == 1 and event.hits[0].broken == 60 and state.party[1].hp == 0, "Shattering Strike pressures the weakest ally and removes unguarded shields")
	state = enemy_state(6)
	state.party[1].hp = 30
	state.party[1].shield = 60
	state.party[1].guard = true
	state.party[1].guard_strength = 0.5
	event = state.apply_enemy()
	check(event.hits[0].broken == 0 and state.party[1].hp == 30 and state.party[1].shield == 29, "Guard protects the shield so it can absorb Shattering Strike")
	state = enemy_state(1)
	state.enemy.hp = 420
	check(Enemy.is_furious(state.enemy) and "fury" in status_ids(state.enemy, true), "Fury appears at the configured low-health threshold")
	check(state.apply_enemy().hits[0].amount == 52, "Fury increases raw damage before DEF is subtracted")

	state = enemy_state(1)
	state.enemy.burn = 18
	state.enemy.burn_turns = 2
	state.enemy.exposed = 0.25
	state.enemy.exposed_turns = 2
	state.enemy.stagger_turns = 1
	state.apply_enemy()
	check(state.enemy.burn_turns == 1 and state.enemy.exposed_turns == 1 and "stagger" not in status_ids(state.enemy, true), "Icons reflect burn, expose, and stagger aging on the enemy action")
	state.apply_enemy()
	check("burn" not in status_ids(state.enemy, true) and "exposed" not in status_ids(state.enemy, true), "Expired enemy effects leave the status model")
	state = Rules.new()
	state.change_speed(state.party[0], "haste", 4)
	state.change_speed(state.party[0], "slow", 3)
	state.finish_round()
	state.finish_round()
	state.finish_round()
	check(Statuses.entries(state.party[0]).is_empty(), "Expired DEX effects disappear after their full rounds")

	state = Rules.new()
	state.enemy.shield = 120
	state.enemy.charging = true
	var saved := Save.capture(state, [], [])
	check(Save.is_valid(saved), "Barrier and charge progress can be saved")
	var restored := Rules.new()
	Save.restore(restored, saved)
	check(restored.enemy.shield == 120 and restored.enemy.charging, "Loading preserves barrier and charge")
	saved.enemy.erase("shield")
	saved.enemy.erase("charging")
	saved.enemy.max_hp = 650
	saved.enemy.hp = 420
	saved.enemy.attack = 39
	check(Save.is_valid(saved), "Old 650-HP encounter saves remain valid")
	Save.restore(restored, saved)
	check(restored.enemy.max_hp == 650 and restored.enemy.shield == 0 and not restored.enemy.charging, "Older saves receive safe defaults for the new enemy state")
	saved.enemy.charging = "yes"
	check(not Save.is_valid(saved), "Malformed charge data is rejected")
	saved.enemy.charging = false
	saved.enemy.max_hp = 0
	check(not Save.is_valid(saved), "Invalid maximum HP is rejected before using it as a save bound")
	saved.enemy.max_hp = 650
	saved.enemy.attack = -1
	check(not Save.is_valid(saved), "Invalid enemy attack values are rejected")
	check(Strum.direction_color(1) != Strum.direction_color(-1), "Up and down strums use distinct shared palette colors")

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	check_rules()
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	for actor in scene.heroes + [scene.foe]:
		check(not actor.has_node("GuitarProps") and not actor.has_node("PianoProps"), "Guitar and piano props are detached from actors")
	var state: BattleState = scene.battle
	state.party[0].shield = 34
	state.party[0].guard = true
	state.party[0].guard_strength = 0.75
	state.change_speed(state.party[0], "haste", 4)
	state.change_speed(state.party[0], "slow", 3)
	state.enemy.shield = 120
	state.enemy.charging = true
	state.enemy.burn = 18
	state.enemy.burn_turns = 2
	state.enemy.exposed = 0.25
	state.enemy.exposed_turns = 2
	state.enemy.stagger_turns = 1
	state.enemy.hp = 420
	state.change_speed(state.enemy, "slow", 4)
	scene.hud._process(0)
	await Helpers.settle(self)
	var row: HBoxContainer = scene.hud.party_statuses[0]
	var enemy_row: HBoxContainer = scene.hud.enemy_statuses
	check(row.get_child_count() == 8 and enemy_row.get_child_count() == 8, "Both sides use editor-authored reusable icon slots")
	check(row.position.y > 699 and row.position.y + row.size.y < 744, "Ally squares sit below MP and above the planned-action label")
	check(enemy_row.position.y > 200, "Enemy squares sit under the shortened title card")
	check(row.get_children().filter(func(slot: Control): return slot.visible).size() == 4, "Shield, guard, haste, and slow each get their own ally icon")
	check(enemy_row.get_children().filter(func(slot: Control): return slot.visible).size() == 7, "Enemy barrier, slow, burn, expose, stagger, charge, and fury each get icons")
	check(row.get_child(0).size.is_equal_approx(Vector2(26, 26)) and row.get_child(0).tooltip_text.contains("34"), "Icons are square and explain effect strength on hover")
	var ids: Array[int] = []
	for slot in row.get_children():
		ids.append(slot.get_instance_id())
	scene.menu.show_actions(state, 0, "skills")
	check(not row.visible and enemy_row.visible, "Nested detail pages hide the party's icon row with its cards")
	scene.menu.show_targets(state, state.actions(0)[4])
	check(not row.visible, "Ally target buttons never overlap status icons")
	scene.restart()
	await Helpers.settle(self)
	check(row.get_children().all(func(slot: Control): return not slot.visible), "Restart clears all displayed statuses")
	for index in range(row.get_child_count()):
		check(row.get_child(index).get_instance_id() == ids[index], "Refresh and restart preserve the authored icon nodes")
	scene.audio.music.stop()
	scene.queue_free()
	await create_timer(0.1).timeout

	var reckless := Balance.simulate(0.75, false)
	var strategic := Balance.simulate(0.75, true)
	var expert := Balance.simulate(1.0, true)
	check(reckless.outcome == "defeat" and reckless.enemy_hp > 0, "Basic-attack spam at 75% accuracy loses the sample fight")
	check(strategic.outcome == "victory" and strategic.rounds >= 6 and strategic.rounds <= 14, "Support and resource decisions make the same 75% accuracy winnable")
	check(strategic.actions.has("guard") and strategic.actions.has("heal") and strategic.actions.has("shield"), "The successful sample actually uses guard, healing, and shields")
	check(expert.outcome == "victory" and expert.rounds < strategic.rounds, "Perfect performances still reward skilled play with a quicker win")
	print("Enemy, status, and balance checks: %d passed, %d failed" % [checks - failures, failures])
	print("75%% sample: basic attacks %s in %d rounds; strategic play %s in %d rounds." % [reckless.outcome, reckless.rounds, strategic.outcome, strategic.rounds])
	quit(1 if failures else 0)
