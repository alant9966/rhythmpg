class_name BattleState
extends RefCounted

## Pure encounter rules. Accuracy is normalized, shared with RhythmSession.
const RhythmStatuses = preload("res://combat/rhythm_statuses.gd")
const Enemy = preload("res://combat/battle_enemy.gd")
const Progression = preload("res://combat/progression.gd")
var party_defaults: Array[Dictionary] = []
var party: Array[Dictionary] = []
var enemy: Dictionary = {}
var encounter_id := "warden"
const JOINT_COST := 30
var joint_charge := 0
var round_number := 1
var turn_cursor := 0
# Shared party supplies. The HP potion keeps its old internal name for save compatibility.
var tonics := 2
var mp_potions := 2
var outcome := ""
var last_event := ""
var queued_actions: Array[Dictionary] = []
var resolution_queue: Array[Dictionary] = []
var resolution_index := 0
var resolution_active := false
const SPEED_FIELDS := ["haste", "haste_turns", "haste_round", "slow", "slow_turns", "slow_round"]
var spent_actors: Array[int] = [] # Migration of saves made after an old-style turn.

func _init() -> void:
	reset()

# Build the starting party, enemy, resources, and empty action queue for a new battle.
func reset() -> void:
	party = [
		{"name": "Rowan", "job": "Warrior", "instrument": "guitar", "hp": 180, "max_hp": 180,
			"mp": 24, "max_mp": 24, "attack": 24, "magic": 8, "defense": 14, "dexterity": 15, "shield": 0, "guard": false, "guard_strength": 0.0},
		{"name": "Lyra", "job": "Mage", "instrument": "piano", "hp": 124, "max_hp": 124,
			"mp": 32, "max_mp": 32, "attack": 10, "magic": 30, "defense": 8, "dexterity": 12, "shield": 0, "guard": false, "guard_strength": 0.0},
		{"name": "Maro", "job": "Percussionist", "instrument": "timpani", "hp": 148, "max_hp": 148,
			"mp": 28, "max_mp": 28, "attack": 28, "magic": 14, "defense": 12, "dexterity": 10, "shield": 0, "guard": false, "guard_strength": 0.0},
	]
	enemy = Enemy.starting_stats(encounter_id)
	for hero in party:
		hero["hex"] = 0
		hero["rhythm_effects"] = {}
	for entity in party + [enemy]:
		for key in SPEED_FIELDS:
			entity[key] = 0
	# These future progression stats are displayed, but do not alter damage or rewards yet.
	for actor in range(party.size()):
		party[actor].strength = [24, 8, 20][actor]
		party[actor].intelligence = [8, 30, 14][actor]
		party[actor].luck = [11, 14, 18][actor]
	party_defaults = party.duplicate(true)
	party.resize(Progression.party_size(progression_stage()))
	joint_charge = 0
	round_number = 1
	turn_cursor = 0
	tonics = 2
	mp_potions = 2
	outcome = ""
	last_event = Enemy.profile(enemy).introduction
	queued_actions.clear()
	resolution_queue.clear()
	resolution_index = 0
	resolution_active = false
	spent_actors.clear()

# Describe each skill here. The menu reads these descriptions and the rules use these IDs.
func actions(actor: int) -> Array[Dictionary]:
	if actor < 0 or actor > 2:
		return []
	var result: Array[Dictionary]
	if actor == 0:
		result = [
			{"id": "attack", "name": "Downstroke", "cost": 0, "target": "enemy", "power": 24,
				"perfect": "CRITICAL x1.5", "description": "Up to 72 damage, scaled by accuracy. Perfect: critical strike for 108 damage. 0% misses."},
			{"id": "rend", "name": "Rending Riff", "cost": 6, "target": "enemy", "power": 44,
				"perfect": "EXPOSE +25% / 2 TURNS", "description": "Up to 112 damage and up to -4 enemy DEX for 2 rounds, scaled by accuracy. Perfect: expose the foe (+25% damage, 2 enemy turns)."},
			{"id": "shield", "name": "Iron Chorus", "cost": 4, "target": "party", "power": 14,
				"perfect": "SHIELD x1.5", "description": "Up to 34 shield HP per ally, scaled by accuracy. Perfect: 51 shield HP. 0% fails."},
		]
	elif actor == 1:
		result = [
			{"id": "attack", "name": "Spark", "cost": 0, "target": "enemy", "power": 22,
				"perfect": "ARCANE CRITICAL x1.5", "description": "Up to 84 magic damage, scaled by accuracy. Perfect: critical bolt for 126 damage. 0% misses."},
			{"id": "flame", "name": "Flame Sonata", "cost": 8, "target": "enemy", "power": 45,
				"perfect": "BURN 18 / 2 TURNS", "description": "Up to 130 damage, scaled by accuracy. Perfect: burn for 18 HP on each of 2 enemy turns."},
			{"id": "heal", "name": "Mending Chord", "cost": 7, "target": "ally", "power": 35,
				"perfect": "RESTORE 6 MP", "description": "Restore up to 80 HP, scaled by accuracy. Perfect: also restore 6 MP. Living allies only. Cleanses Thorn Hex."},
		]
	else:
		result = [
			{"id": "attack", "name": "Drumstrike", "cost": 0, "target": "enemy", "power": 24,
				"perfect": "THUNDER CRITICAL x1.5", "description": "Up to 80 damage, scaled by accuracy. Perfect: a 120-damage thunder critical."},
			{"id": "thunder", "name": "Thunder Roll", "cost": 8, "target": "enemy", "power": 42,
				"perfect": "STAGGER / SKIP ENEMY RESPONSE", "description": "Up to 116 damage, scaled by accuracy. Perfect: stagger the enemy, skipping its next response."},
			{"id": "rally", "name": "Rallying Beat", "cost": 6, "target": "party", "power": 4,
				"perfect": "PARTY HEAL 20 HP", "description": "Restore up to 4 MP and grant up to +4 DEX for 2 rounds to every living ally, scaled by accuracy. Perfect: also restore 20 HP each."},
		]
	result.append({"id": "guard", "name": "Guard / Recover", "cost": 0, "target": "self", "power": 0,
		"perfect": "FULL BLOCK / +4 BONUS MP", "description": "Play your instrument: up to 75% next-hit reduction and 4 MP, scaled by accuracy. Perfect: full block and 8 MP."})
	# Items share the action queue, but are shown in their own menu and skip rhythm.
	result.append({"id": "tonic", "name": "HP Potion", "cost": 0, "target": "ally", "power": 65,
		"description": "Restore 65 HP, or revive a fallen ally with 55 HP. Shared by the whole party. HP potions cleanse Thorn Hex."})
	result.append({"id": "ether", "name": "MP Potion", "cost": 0, "target": "ally", "power": 12,
		"description": "Restore 12 MP to a living ally. Shared by the whole party."})
	# Early support moves use standard charts; their advanced charts unlock with the full kit.
	if progression_stage() < Progression.COMPLETE:
		for action in result:
			if action.id == Progression.SUPPORT[actor]:
				action["rhythm_tier"] = "standard"
	for action in result:
		if action.id == "shield" and progression_stage() >= 2:
			action.description += " Grants Adagio: slower note travel for the next performance."
		if action.id == "heal" and progression_stage() >= 3:
			action.description += " Grants Clarity for 2 performances."
		if action.id == "rally" and progression_stage() >= 3:
			action.description += " Grants Adagio for 2 performances."
		if action.id == "guard" and progression_stage() >= 4:
			action.description += " Grants Clarity for the next performance."
	if encounter_id == "executioner" and actor == 0:
		result.append({"id": "joint", "name": "Joint Finale", "cost": 0, "target": "enemy", "power": 0, "rhythm_tier": "advanced", "perfect": "SHATTER / STAGGER", "description": "Spend 30 party charge. All three heroes must be standing. Play advanced guitar, piano, then drums. Deals up to 500 damage, shatters the enemy barrier, and staggers on 100%. Uses Rowan's action."})
	return result

func joint_ready() -> bool:
	return encounter_id == "executioner" and joint_charge >= JOINT_COST and party.size() == 3 and party.all(func(hero): return hero.hp > 0)

func progression_stage() -> int:
	return int(Enemy.profile(enemy).progression_stage)

func is_action_unlocked(actor: int, action_id: String) -> bool:
	return Progression.unlocked(progression_stage(), actor, action_id)

func unlocked_actions(actor: int) -> Array[Dictionary]:
	return actions(actor).filter(func(action): return is_action_unlocked(actor, action.id))

# Check whether this actor can pay for and use the action on their current turn.
func can_use(actor: int, action: Dictionary) -> bool:
	return actor >= 0 and actor < party.size() and is_action_unlocked(actor, str(action.get("id", ""))) and (action.get("id") != "joint" or joint_ready()) and outcome.is_empty() and turn_cursor == actor and party[actor].hp > 0 and party[actor].mp >= action.cost and (not is_item(action) or item_count(action.id) > 0)

static func is_item(action: Dictionary) -> bool:
	return action.get("id", "") in ["tonic", "ether"]

func item_count(id: String) -> int:
	match id:
		"tonic": return tonics
		"ether": return mp_potions
		_: return 0

# Reserve shared items while planning, but only consume them when their action runs.
func available_item(id: String) -> int:
	var reserved := 0
	for entry in queued_actions:
		if entry.action_id == id:
			reserved += 1
	return maxi(0, item_count(id) - reserved)

func action_for(actor: int, id: String) -> Dictionary:
	for action in actions(actor):
		if action.id == id:
			return action
	return {}

func queued_for(actor: int) -> Dictionary:
	for entry in queued_actions:
		if entry.actor == actor:
			return entry
	return {}

# Reserve items promised by earlier choices so the party cannot plan to use too many.
func available_tonics() -> int:
	return available_item("tonic")

func can_plan(actor: int, action: Dictionary) -> bool:
	return not resolution_active and actor not in spent_actors and queued_for(actor).is_empty() and can_use(actor, action) and (not is_item(action) or available_item(action.id) > 0)

# Going back releases the previous choice and its item reservation; no resources were spent.
func undo_previous_plan() -> bool:
	if resolution_active or not outcome.is_empty() or queued_actions.is_empty():
		return false
	var previous: Dictionary = queued_actions.pop_back()
	turn_cursor = int(previous.actor)
	return true

func next_planner() -> int:
	for actor in range(party.size()):
		if party[actor].hp > 0 and actor not in spent_actors and queued_for(actor).is_empty():
			return actor
	return -1

# Store the chosen skill and target. Planning does not spend MP or change anyone's HP.
func queue_action(actor: int, action: Dictionary, target: int, accuracy: float = -1.0) -> bool:
	if not can_plan(actor, action) or action_for(actor, action.id).is_empty():
		return false
	if action.target == "ally" and (target < 0 or target >= party.size() or (action.id != "tonic" and party[target].hp <= 0)):
		return false
	# Scores are earned at execution. Optional scores support standalone rules callers.
	var entry := {"actor": actor, "action_id": action.id, "target": target}
	if accuracy >= 0:
		entry.accuracy = clampf(accuracy, 0, 1)
	queued_actions.append(entry)
	var next := next_planner()
	if next >= 0:
		turn_cursor = next
	return true

# DEX sets action order; haste and slow modify it. The enemy follows the ally IDs.
func effective_speed(actor: int) -> int:
	var entity: Dictionary = enemy if actor == party.size() else party[actor]
	return maxi(1, int(entity.dexterity) + int(entity.get("haste", 0)) - int(entity.get("slow", 0)))

func speed_order() -> Array[int]:
	var order: Array[int] = []
	for actor in range(party.size()):
		if party[actor].hp > 0 and actor not in spent_actors:
			order.append(actor)
	if enemy.hp > 0:
		order.append(party.size())
	order.sort_custom(_acts_before)
	return order

# The display and the real queue share this comparison, including speed ties.
func _acts_before(a: int, b: int) -> bool:
	var speed_a := effective_speed(a)
	var speed_b := effective_speed(b)
	return a < b if speed_a == speed_b else speed_a > speed_b

# Preview the queue without consuming actions or changing the current actor.
func display_action_order() -> Array[int]:
	if not outcome.is_empty():
		return []
	if not resolution_active:
		return speed_order()
	var waiting: Array[int] = []
	for index in range(resolution_index, resolution_queue.size()):
		var actor := int(resolution_queue[index].actor)
		if _combatant_alive(actor):
			waiting.append(actor)
	waiting.sort_custom(_acts_before)
	var result: Array[int] = []
	# Taking an action advances the queue before its rhythm and animation begin.
	# Keep that committed actor first; speed changes affect only waiting actions.
	if resolution_index > 0 and _combatant_alive(turn_cursor):
		result.append(turn_cursor)
	result.append_array(waiting)
	return result

func _combatant_alive(actor: int) -> bool:
	return enemy.hp > 0 if actor == party.size() else party[actor].hp > 0

# Once every living ally has chosen, add the enemy to the same action queue.
func begin_resolution() -> bool:
	if resolution_active or not outcome.is_empty() or next_planner() >= 0 or queued_actions.is_empty():
		return false
	resolution_queue = queued_actions.duplicate(true)
	resolution_queue.append({"actor": party.size(), "action_id": "enemy", "target": -1})
	resolution_index = 0
	resolution_active = true
	return true

# Choose the fastest remaining combatant, skipping allies who have fallen since planning.
func take_next_action() -> Dictionary:
	_check_outcome()
	if not resolution_active or not outcome.is_empty():
		return {}
	# Reorder only the unacted suffix. Haste/slow cannot grant extra actions.
	var pending: Array[Dictionary] = []
	for index in range(resolution_index, resolution_queue.size()):
		pending.append(resolution_queue[index])
	pending.sort_custom(func(a: Dictionary, b: Dictionary):
		return _acts_before(int(a.actor), int(b.actor)))
	for index in range(pending.size()):
		resolution_queue[resolution_index + index] = pending[index]
	while resolution_index < resolution_queue.size():
		var entry: Dictionary = resolution_queue[resolution_index]
		resolution_index += 1
		if entry.actor < party.size() and party[entry.actor].hp <= 0:
			continue
		turn_cursor = int(entry.actor)
		return entry.duplicate(true)
	return {}

# Keep the stronger speed effect and refresh its duration instead of adding it repeatedly.
func change_speed(entity: Dictionary, kind: String, amount: int) -> void:
	entity[kind] = maxi(int(entity.get(kind, 0)), amount)
	entity[kind + "_turns"] = 2
	entity[kind + "_round"] = round_number

# Count down speed effects only after their application round, giving them two full later rounds.
func _tick_speed() -> void:
	for entity in party + [enemy]:
		for kind in ["haste", "slow"]:
			if int(entity.get(kind + "_turns", 0)) > 0 and int(entity.get(kind + "_round", 0)) < round_number:
				entity[kind + "_turns"] -= 1
				if entity[kind + "_turns"] == 0:
					entity[kind] = 0

# Clear the finished choices, age speed effects, and restore a little MP before planning again.
func finish_round() -> void:
	_check_outcome()
	if not outcome.is_empty():
		return
	queued_actions.clear()
	resolution_queue.clear()
	resolution_index = 0
	resolution_active = false
	spent_actors.clear()
	_tick_speed()
	round_number += 1
	for hero in party:
		if hero.hp > 0:
			hero.mp = mini(hero.max_mp, hero.mp + 2)
	turn_cursor = next_planner()

# The enemy helper reads the editable rotation without changing encounter state.
func intent() -> Dictionary:
	return Enemy.intent(self)

# Change the battle numbers and return an event describing what the animation should show.
func apply_player(actor: int, action: Dictionary, target: int, accuracy: float) -> Dictionary:
	if not can_use(actor, action):
		return {}
	if action.target == "ally" and (target < 0 or target >= party.size() or (action.id != "tonic" and party[target].hp <= 0)):
		return {}
	# Accuracy is a fraction: 0 means 0%, and 1 means 100%. MP is paid even on a miss.
	var before_effects: Array = party.map(func(hero): return hero.rhythm_effects.duplicate(true))
	var a := clampf(accuracy, 0.0, 1.0)
	party[actor].mp -= int(action.cost)
	if encounter_id == "executioner":
		joint_charge = mini(JOINT_COST, joint_charge + int(action.cost))
	if action.id == "joint":
		joint_charge = 0
	var perfect: bool = a == 1.0 and not is_item(action)
	var event := {"id": action.id, "actor": actor, "target": target, "accuracy": a, "amount": 0, "hits": [],
		"missed": a == 0.0 and not is_item(action), "perfect": perfect, "bonus": "", "mp": 0}
	# Return before any healing, damage, guard, or bonus effect can happen at zero accuracy.
	if event.missed:
		last_event = "%s MISSED — 0%% accuracy. No effect." % action.name
		return event
	if perfect:
		event.bonus = action.get("perfect", "")
	match action.id:
		"joint":
			enemy.shield = 0
			event.amount = roundi(500 * a)
			enemy.hp = maxi(0, enemy.hp - event.amount)
			if perfect:
				enemy.stagger_turns = 1
			last_event = "Joint Finale deals %d damage and shatters the barrier!" % event.amount
		"ether":
			mp_potions -= 1
			var before: int = party[target].mp
			party[target].mp = mini(party[target].max_mp, before + 12)
			event.mp = party[target].mp - before
			last_event = "%s restores %d MP to %s." % [party[actor].name, event.mp, party[target].name]
		"guard":
			party[actor].guard = true
			party[actor].guard_strength = 1.0 if perfect else 0.75 * a
			event.amount = roundi(party[actor].guard_strength * 100)
			event.mp = 8 if perfect else maxi(1, roundi(4 * a))
			party[actor].mp = mini(party[actor].max_mp, party[actor].mp + event.mp)
			last_event = "%s guards the next hit by %d%% and recovers %d MP." % [party[actor].name, event.amount, event.mp]
		"tonic", "heal":
			party[target].hex = 0 # A successful restorative action cleanses Vesper's mark.
			var amount: int = 65 if action.id == "tonic" else maxi(1, roundi(80 * a))
			if action.id == "tonic":
				tonics -= 1
				if party[target].hp == 0:
					amount = 55
			var before: int = party[target].hp
			party[target].hp = mini(party[target].max_hp, party[target].hp + amount)
			event.amount = party[target].hp - before
			if perfect:
				var mp_before: int = party[target].mp
				party[target].mp = mini(party[target].max_mp, party[target].mp + 6)
				event.mp = party[target].mp - mp_before
			last_event = "%s restores %d HP to %s." % [party[actor].name, event.amount, party[target].name]
		"shield":
			event.amount = 51 if perfect else maxi(1, roundi(34 * a))
			for hero in party:
				if hero.hp > 0:
					hero.shield = maxi(hero.shield, event.amount)
			last_event = "Iron Chorus grants each living ally a %d HP shield." % event.amount
		"rally":
			event.amount = maxi(1, roundi(4 * a))
			for hero in party:
				if hero.hp > 0:
					hero.mp = mini(hero.max_mp, hero.mp + event.amount)
					change_speed(hero, "haste", maxi(1, roundi(4 * a)))
					if perfect:
						hero.hp = mini(hero.max_hp, hero.hp + 20)
			last_event = "Rallying Beat restores up to %d MP and grants +%d DEX to every living ally." % [event.amount, maxi(1, roundi(4 * a))]
		_:
			event.amount = damage_for(actor, action, a)
			# Ironbark absorbs direct hits. Rending's slow and perfect-hit effects still apply.
			event.absorbed = mini(enemy.shield, event.amount)
			enemy.shield -= event.absorbed
			event.amount -= event.absorbed
			enemy.hp = maxi(0, enemy.hp - event.amount)
			if action.id == "rend":
				change_speed(enemy, "slow", maxi(1, roundi(4 * a)))
			if perfect and action.id == "rend":
				enemy.exposed = 0.25
				enemy.exposed_turns = 2
			if perfect and action.id == "flame":
				enemy.burn = 18
				enemy.burn_turns = 2
			if perfect and action.id == "thunder":
				enemy.stagger_turns = 1
			last_event = "%s deals %d damage — %.1f%% accuracy." % [action.name, event.amount, a * 100]
	if a > 0 or is_item(action):
		if action.id in ["tonic", "heal"]:
			RhythmStatuses.cleanse(party[target])
		if progression_stage() >= 2 and action.id == "shield":
			for hero in party:
				RhythmStatuses.apply(hero, "adagio")
		if progression_stage() >= 3:
			if action.id == "heal":
				RhythmStatuses.apply(party[target], "clarity", 2)
			if action.id == "rally":
				for hero in party:
					RhythmStatuses.apply(hero, "adagio", 2)
		if progression_stage() >= 4 and action.id == "guard":
			RhythmStatuses.apply(party[actor], "clarity")
	event["rhythm_changes"] = RhythmStatuses.changes(before_effects, party, str(action.id), target, actor)
	if perfect:
		last_event += " PERFECT: " + str(event.bonus) + "."
	_check_outcome()
	return event

# Use the same formula in combat and skill descriptions so previews stay accurate.
# STR and INT are intentionally not used yet; attack/magic retain prototype balance.
func damage_for(actor: int, action: Dictionary, accuracy: float) -> int:
	if action.get("id") == "joint":
		return roundi(500 * clampf(accuracy, 0, 1))
	if accuracy <= 0 or action.target != "enemy":
		return 0
	var a := clampf(accuracy, 0, 1)
	var stat: int = party[actor].magic if actor == 1 else party[actor].attack
	var defense: int = enemy.resist if actor == 1 else enemy.defense
	var critical := 1.5 if a == 1.0 and action.id == "attack" else 1.0
	return maxi(1, roundi(maxi(1, action.power + stat - defense) * 2.0 * a * critical * (1.0 + float(enemy.exposed))))

# Enemy rules remain separate from player skills and all presentation nodes.
func apply_enemy() -> Dictionary:
	return Enemy.act(self)

# End the battle when the enemy falls or no party member has HP remaining.
func _check_outcome() -> void:
	if enemy.hp <= 0:
		outcome = "victory"
	elif party.all(func(hero: Dictionary): return hero.hp <= 0):
		outcome = "defeat"
