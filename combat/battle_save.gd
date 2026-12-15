extends RefCounted
## Pure save validation and legacy migration. Scene restart/checkpoints are external.
const Rules = preload("res://combat/battle_state.gd")

# Copy the battle into plain values that can be written to a save file without scene nodes.
static func capture(state: BattleState, history: Array[String], scores: Array[float]) -> Dictionary:
	return {"flow": "execution_rhythm", "progression_revision": 2, "joint_charge": state.joint_charge, "encounter_id": state.encounter_id, "progression_stage": state.progression_stage(), "party": state.party.duplicate(true), "enemy": state.enemy.duplicate(true),
		"round": state.round_number, "turn": state.turn_cursor, "tonics": state.tonics, "mp_potions": state.mp_potions,
		"outcome": state.outcome, "history": history.duplicate(), "resonance": scores.duplicate(),
		"queue": state.queued_actions.duplicate(true) if not state.resolution_active else [],
		"spent": state.spent_actors.duplicate(),
		"summary": "Round %d · %s" % [state.round_number, "Command" if state.outcome.is_empty() else state.outcome.capitalize()]}

# Reject missing fields, impossible values, and inconsistent progress before restoring anything.
static func is_valid(data: Dictionary) -> bool:
	if not _in_range(data.get("joint_charge", 0), 0, Rules.JOINT_COST):
		return false
	if not _in_range(data.get("progression_revision", 1), 1, 2):
		return false
	if not data.get("party") is Array or data.party.size() not in [1, 2, 3] or not data.get("enemy") is Dictionary:
		return false
	var template = Rules.new()
	var id = data.get("encounter_id", "warden")
	if id not in ["warden", "witch", "king", "executioner"] or data.enemy.get("encounter_id", id) != id:
		return false
	template.encounter_id = id
	template.reset()
	template.joint_charge = int(data.get("joint_charge", 0))
	if data.get("progression_revision", 1) >= 2 and (not data.has("progression_stage") or data.party.size() != template.party.size()):
		return false
	if data.has("progression_stage") and data.progression_stage != template.progression_stage():
		return false
	for i in range(data.party.size()):
		if not data.party[i] is Dictionary:
			return false
		var hero: Dictionary = data.party[i]
		if not Rules.RhythmStatuses.valid(hero.get("rhythm_effects", {})):
			return false
		for key in template.party_defaults[i]:
			if key in ["guard_strength", "dexterity", "strength", "intelligence", "luck", "hex", "rhythm_effects"] or key in Rules.SPEED_FIELDS:
				continue # Optional fields are checked separately so older saves still load.
			if not hero.has(key):
				return false
			if key not in ["hp", "mp", "shield", "guard", "defense"] and hero[key] != template.party_defaults[i][key]:
				return false
		if not _in_range(hero.hp, 0, hero.max_hp) or not _in_range(hero.mp, 0, hero.max_mp) or not _in_range(hero.shield, 0, 1000) or not hero.guard is bool:
			return false
		if hero.has("guard_strength") and not _in_range(hero.guard_strength, 0, 1, false):
			return false
		if not _in_range(_saved_dexterity(hero), 1, 999) or not _in_range(hero.defense, 0, 999):
			return false
		if not _in_range(hero.get("hex", 0), 0, 100):
			return false
		for key in ["strength", "intelligence", "luck"]:
			if hero.has(key) and not _in_range(hero[key], 0, 999):
				return false
	for key in template.enemy:
		if key == "encounter_id":
			continue
		if key in ["dexterity", "shield", "charging"] or key in Rules.SPEED_FIELDS or (key == "stagger_turns" and not data.enemy.has(key)):
			continue
		if not data.enemy.has(key):
			return false
		# Validate saved balance values below, rather than invalidating saves after tuning.
		if key in ["max_hp", "attack"]:
			continue
		if key not in ["hp", "burn", "burn_turns", "exposed", "exposed_turns", "stagger_turns", "speed"] and data.enemy[key] != template.enemy[key]:
			return false
	if not _in_range(data.enemy.max_hp, 1, 100000) or not _in_range(data.enemy.attack, 0, 999):
		return false
	if not _in_range(data.enemy.hp, 0, data.enemy.max_hp) or not _in_range(data.enemy.burn, 0, 100) or not _in_range(data.enemy.burn_turns, 0, 2) or not _in_range(data.enemy.exposed, 0, 1, false) or not _in_range(data.enemy.exposed_turns, 0, 2):
		return false
	if not _in_range(data.enemy.get("shield", 0), 0, 1000) or not data.enemy.get("charging", false) is bool:
		return false
	if not _in_range(_saved_dexterity(data.enemy), 1, 999):
		return false
	for entity in data.party + [data.enemy]:
		for key in Rules.SPEED_FIELDS:
			var high := 100000 if key.ends_with("_round") else (2 if key.ends_with("_turns") else 999)
			if not _in_range(entity.get(key, 0), 0, high):
				return false
	if not _in_range(data.enemy.get("stagger_turns", 0), 0, 1):
		return false
	if not _in_range(data.get("round"), 1, 100000) or not _in_range(data.get("turn"), 0, data.party.size()) or not _in_range(data.get("tonics"), 0, 2) or data.get("outcome") not in ["", "victory", "defeat"]:
		return false
	if data.outcome.is_empty() and (data.turn == data.party.size() or data.party[int(data.turn)].hp <= 0 or data.enemy.hp <= 0):
		return false
	if data.outcome == "victory" and data.enemy.hp != 0:
		return false
	if data.outcome == "defeat" and data.party.any(func(hero: Dictionary): return hero.hp > 0):
		return false
	if not data.get("history") is Array or not data.get("resonance") is Array:
		return false
	for entry in data.history:
		if not entry is String:
			return false
	for value in data.resonance:
		if not _in_range(value, 0, 1, false):
			return false
	if not _in_range(data.get("mp_potions", 2), 0, 2):
		return false
	if not _valid_queue(data):
		return false
	var story = data.get("story_seen", {})
	if not story is Dictionary: return false
	for key in story:
		if key not in ["opening", "warden", "witch", "king", "executioner"] or story[key] != true: return false
	var tutorials = data.get("tutorial_seen", {})
	if not tutorials is Dictionary:
		return false
	for key in tutorials:
		if key not in ["fight_1", "fight_2", "fight_3", "fight_4", "rhythm_adagio", "rhythm_statuses", "instrument_guitar", "instrument_piano", "instrument_timpani", "piano_holds"] or tutorials[key] != true:
			return false
	var context = data.get("return_context", {})
	if not context is Dictionary:
		return false
	if not context.is_empty():
		if context.get("scene") not in ["res://scenes/maps/overworld_map_1.tscn", "res://scenes/maps/overworld_map_2.tscn", "res://scenes/maps/overworld_map_3.tscn", "res://scenes/maps/overworld_map_4.tscn"] or context.get("player") != "Warrior" or context.get("encounter") not in ["static_enemy_1", "static_enemy_2", "static_enemy_3", "static_enemy_4"]:
			return false
		var area: int = ["warden", "witch", "king", "executioner"].find(id) + 1
		if (context.scene != "res://scenes/maps/overworld_map_%d.tscn" % area and not (area == 4 and context.scene == "res://scenes/maps/overworld_map_3.tscn")) or context.encounter != "static_enemy_%d" % area:
			return false
		if not context.get("position") is Array or context.position.size() != 2:
			return false
		for coordinate in context.position:
			if not _in_range(coordinate, -2000, 2000, false):
				return false
	return true

# Check that each ally has at most one choice and that targets, resources, and the next planner agree.
static func _valid_queue(data: Dictionary) -> bool:
	var queue = data.get("queue", [])
	var spent = data.get("spent", [])
	var count: int = data.party.size()
	if not queue is Array or queue.size() > count or not spent is Array or spent.size() > count:
		return false
	var seen := {}
	for actor in spent:
		if not _in_range(actor, 0, count - 1) or seen.has(int(actor)):
			return false
		seen[int(actor)] = true
	var reserved_tonics := 0
	var reserved_mp := 0
	var template = Rules.new()
	template.encounter_id = str(data.get("encounter_id", "warden"))
	template.reset()
	template.joint_charge = int(data.get("joint_charge", 0))
	for entry in queue:
		if not entry is Dictionary or not _in_range(entry.get("actor"), 0, count - 1) or not entry.get("action_id") is String or (entry.has("accuracy") and not _in_range(entry.accuracy, 0, 1, false)) or not _in_range(entry.get("target"), -1, count - 1):
			return false
		var actor := int(entry.actor)
		if seen.has(actor) or data.party[actor].hp <= 0:
			return false
		seen[actor] = true
		var action: Dictionary = template.action_for(actor, entry.action_id)
		if data.get("progression_revision", 1) >= 2 and not template.is_action_unlocked(actor, entry.action_id):
			return false
		if entry.action_id == "joint" and (data.get("joint_charge", 0) < Rules.JOINT_COST or data.party.any(func(hero): return hero.hp <= 0)):
			return false
		if action.is_empty() or data.party[actor].mp < action.cost:
			return false
		if action.target == "ally":
			if entry.target < 0 or (action.id != "tonic" and data.party[int(entry.target)].hp <= 0):
				return false
		elif entry.target != -1:
			return false
		if action.id == "tonic":
			reserved_tonics += 1
		if action.id == "ether":
			reserved_mp += 1
	if reserved_tonics > data.tonics or reserved_mp > data.get("mp_potions", 2):
		return false
	if data.outcome.is_empty() and data.has("queue"):
		var next := -1
		for actor in range(count):
			if data.party[actor].hp > 0 and not seen.has(actor):
				next = actor
				break
		if next != int(data.turn):
			return false
	return true

# Check numeric values carefully: saved JSON numbers must be finite and within the allowed limits.
static func _in_range(value: Variant, low: float, high: float, integer: bool = true) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high and (not integer or value == floor(value))

# Start with current defaults, then copy saved progress while allowing older save formats.
static func restore(state: BattleState, data: Dictionary) -> void:
	if not is_valid(data):
		return
	state.encounter_id = str(data.get("encounter_id", "warden"))
	state.reset()
	state.joint_charge = int(data.get("joint_charge", 0))
	for i in range(mini(data.party.size(), state.party.size())):
		for key in state.party[i]:
			if key == "rhythm_effects":
				state.party[i][key] = data.party[i].get(key, {}).duplicate(true)
				for effect in state.party[i][key]:
					state.party[i][key][effect] = int(state.party[i][key][effect])
				continue
			if key == "hex":
				state.party[i].hex = int(data.party[i].get("hex", 0))
				continue
			if key == "dexterity":
				state.party[i][key] = int(_saved_dexterity(data.party[i]))
				continue
			if key in ["strength", "intelligence", "luck"]:
				state.party[i][key] = int(data.party[i].get(key, state.party[i][key]))
				continue
			if key in Rules.SPEED_FIELDS:
				state.party[i][key] = int(data.party[i].get(key, 0))
				continue
			if key == "guard_strength":
				state.party[i][key] = float(data.party[i].get(key, 0.5 if data.party[i].guard else 0.0))
				continue
			state.party[i][key] = int(data.party[i][key]) if state.party[i][key] is int else data.party[i][key]
	for key in state.enemy:
		if key == "encounter_id":
			continue
		if key == "charging":
			state.enemy[key] = bool(data.enemy.get(key, false))
			continue
		if key == "dexterity":
			state.enemy[key] = int(_saved_dexterity(data.enemy))
			continue
		state.enemy[key] = int(data.enemy.get(key, 0)) if state.enemy[key] is int else data.enemy[key]
	# Bring pre-progression saves onto the easier encounter without increasing its HP ratio.
	var chosen := Rules.Enemy.profile(state.enemy)
	if state.progression_stage() < Rules.Progression.COMPLETE:
		state.enemy.hp = ceili(float(state.enemy.hp) / state.enemy.max_hp * chosen.maximum_hp)
		state.enemy.max_hp = chosen.maximum_hp
		state.enemy.attack = chosen.attack
		state.enemy.dexterity = chosen.dexterity
	if chosen.charged_attack == null:
		state.enemy.charging = false
	state.round_number = int(data.round)
	state.turn_cursor = int(data.turn)
	state.tonics = int(data.tonics)
	state.mp_potions = int(data.get("mp_potions", 2))
	state.outcome = data.outcome
	if state.outcome == "defeat":
		for actor in range(data.party.size(), state.party.size()):
			state.party[actor].hp = 0
	state.queued_actions.clear()
	for entry in data.get("queue", []):
		if int(entry.actor) >= state.party.size() or not state.is_action_unlocked(int(entry.actor), str(entry.action_id)) or int(entry.target) >= state.party.size():
			continue
		state.queued_actions.append({"actor": int(entry.actor), "action_id": str(entry.action_id),
			"target": int(entry.target)})
	state.spent_actors.clear()
	if data.has("queue"):
		for actor in data.get("spent", []):
			if int(actor) < state.party.size():
				state.spent_actors.append(int(actor))
	elif state.outcome.is_empty():
		# Legacy mid-round saves already applied earlier actors' effects.
		for actor in range(mini(state.turn_cursor, state.party.size())):
			state.spent_actors.append(actor)
	state._check_outcome()
	if state.outcome.is_empty():
		state.turn_cursor = state.next_planner()
		if state.turn_cursor < 0:
			# A legacy round may already have spent every hero remaining in the smaller party.
			state.finish_round()

# Saves from before the stat rename stored DEX under the name speed.
static func _saved_dexterity(entity: Dictionary) -> Variant:
	return entity.get("dexterity", entity.get("speed"))
