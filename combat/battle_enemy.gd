extends RefCounted
## Enemy decisions and effects. Presentation consumes the returned event separately.
static var encounter: Resource = preload("res://combat/warden_encounter.tres")
static var witch: Resource = preload("res://combat/witch_encounter.tres")
static var executioner: Resource = preload("res://combat/executioner_encounter.tres")
static var king: Resource = preload("res://combat/king_encounter.tres")

static func profile_for_id(id: String) -> Resource:
	assert(id in ["warden", "witch", "king", "executioner"], "Unknown enemy encounter.")
	return executioner if id == "executioner" else king if id == "king" else (witch if id == "witch" else encounter)

static func profile(enemy: Dictionary) -> Resource:
	return profile_for_id(str(enemy.get("encounter_id", "warden")))

static func starting_stats(id: String = "warden") -> Dictionary:
	var chosen := profile_for_id(id)
	assert(not chosen.rotation.is_empty(), "Assign an enemy move rotation.")
	return {"name": chosen.title, "encounter_id": id, "hp": chosen.maximum_hp, "max_hp": chosen.maximum_hp,
		"attack": chosen.attack, "defense": chosen.defense, "resist": chosen.resistance,
		"dexterity": chosen.dexterity, "burn": 0, "burn_turns": 0, "exposed": 0.0,
		"exposed_turns": 0, "stagger_turns": 0, "shield": 0, "charging": false}

static func is_furious(enemy: Dictionary) -> bool:
	return enemy.hp > 0 and float(enemy.hp) / float(enemy.max_hp) <= profile(enemy).fury_threshold

# A stored charge survives a stagger and overrides the normal rotation.
static func intent(state: RefCounted) -> Dictionary:
	if state.enemy.stagger_turns > 0:
		return {"id": "stagger", "name": "Staggered", "target": -2, "kind": "skip", "description": "The enemy will skip its response."}
	var chosen := profile(state.enemy)
	var move: Resource = chosen.charged_attack if state.enemy.charging and chosen.charged_attack != null else chosen.rotation[(state.round_number - 1) % chosen.rotation.size()]
	return {"id": move.id, "name": move.title, "target": _target(state, move.target_mode),
		"kind": move.kind, "description": move.description, "move": move}

static func _target(state: RefCounted, mode: String) -> int:
	if mode == "all":
		return -1
	if mode == "self":
		return -2
	var living: Array[int] = []
	for actor in range(state.party.size()):
		if state.party[actor].hp > 0:
			living.append(actor)
	if living.is_empty():
		return -2
	if mode == "highest_hp":
		living.sort_custom(func(a: int, b: int):
			return a < b if state.party[a].hp == state.party[b].hp else state.party[a].hp > state.party[b].hp)
		return living[0]
	if mode == "highest_mp":
		living.sort_custom(func(a: int, b: int):
			return a < b if state.party[a].mp == state.party[b].mp else state.party[a].mp > state.party[b].mp)
		return living[0]
	if mode == "lowest_hp":
		living.sort_custom(func(a: int, b: int):
			var hp_a := float(state.party[a].hp) / float(state.party[a].max_hp)
			var hp_b := float(state.party[b].hp) / float(state.party[b].max_hp)
			return a < b if is_equal_approx(hp_a, hp_b) else hp_a < hp_b)
		return living[0]
	var start: int = (state.round_number - 1) % state.party.size()
	for offset in range(state.party.size()):
		var actor: int = (start + offset) % state.party.size()
		if actor in living:
			return actor
	return living[0]

static func act(state: RefCounted) -> Dictionary:
	if state.turn_cursor != state.party.size() or not state.outcome.is_empty():
		return {}
	var enemy: Dictionary = state.enemy
	var event := {"id": "enemy", "hits": [], "burn": 0, "name": "", "staggered": false, "barrier": 0, "charging": false, "healed": 0, "cleansed_burn": false}
	# Lingering fire bypasses Ironbark; a burn kill prevents any further enemy effects.
	if enemy.burn_turns > 0:
		event.burn = enemy.burn
		enemy.hp = maxi(0, enemy.hp - enemy.burn)
		enemy.burn_turns -= 1
		state._check_outcome()
		if not state.outcome.is_empty():
			state.last_event = "%s falls to the lingering flame." % enemy.name
			return event
	if enemy.stagger_turns > 0:
		enemy.stagger_turns -= 1
		event.staggered = true
		event.name = "STAGGERED"
		state.last_event = "Thunder Roll staggered %s - its response is skipped." % enemy.name
		_tick_expose(enemy)
		return event
	var next := intent(state)
	var move: Resource = next.move
	event.name = next.name
	match move.kind:
		"heal":
			var before: int = enemy.hp
			enemy.hp = mini(enemy.max_hp, enemy.hp + move.heal_hp)
			event.healed = enemy.hp - before
			if move.cleanse_burn:
				event.cleansed_burn = enemy.burn_turns > 0
				enemy.burn = 0
				enemy.burn_turns = 0
			state.last_event = "%s restores %d HP." % [move.title, event.healed]
			if event.cleansed_burn:
				state.last_event += " Lingering flames fade."
		"barrier":
			enemy.shield = maxi(enemy.shield, move.barrier_hp)
			event.barrier = enemy.shield
			state.last_event = "%s raises a %d HP barrier. Burning bypasses it." % [move.title, enemy.shield]
		"charge":
			enemy.charging = true
			event.charging = true
			if move.self_expose > 0:
				enemy.exposed = maxf(enemy.exposed, move.self_expose)
				enemy.exposed_turns = 2
			state.last_event = move.description
		_:
			if move == profile(enemy).charged_attack:
				enemy.charging = false
			for actor in range(state.party.size()):
				if state.party[actor].hp > 0 and (next.target == -1 or next.target == actor):
					var hit := _hit(state, actor, move)
					event.hits.append(hit)
					if move.lifesteal > 0:
						var before: int = enemy.hp
						enemy.hp = mini(enemy.max_hp, enemy.hp + roundi(hit.hp_lost * move.lifesteal))
						event.healed += enemy.hp - before
			state.last_event = str(next.name) + " strikes the party."
	if move.recoil > 0:
		enemy.hp = maxi(0, enemy.hp - move.recoil)
		state.last_event += " Recoil costs %d HP." % move.recoil
	_tick_expose(enemy)
	state._check_outcome()
	return event

static func _hit(state: RefCounted, actor: int, move: Resource) -> Dictionary:
	var hero: Dictionary = state.party[actor]
	var raw: int = state.enemy.attack if move.use_base_attack else move.power
	if is_furious(state.enemy):
		raw = roundi(raw * profile(state.enemy).fury_multiplier)
	var detonated: int = int(hero.get("hex", 0)) if move.detonate_hex else 0
	raw += detonated
	if move.execution_bonus > 0 and hero.hp * 2 < hero.max_hp:
		raw += move.execution_bonus
	if move.detonate_hex:
		hero.hex = 0
	var damage := maxi(1, raw - int(hero.defense))
	var broken := 0
	# Any successful Guard preserves the shield against Shattering Strike.
	if move.break_shields and not hero.guard:
		broken = int(hero.shield)
		hero.shield = 0
	if hero.guard:
		damage = ceili(damage * (1.0 - float(hero.guard_strength)))
		hero.guard = false
		hero.guard_strength = 0.0
	var absorbed := mini(hero.shield, damage)
	hero.shield -= absorbed
	damage -= absorbed
	var hp_lost := mini(hero.hp, damage)
	hero.hp = maxi(0, hero.hp - damage)
	var hexed := 0
	if damage > 0 and hero.hp > 0 and move.apply_hex > 0:
		hero.hex = maxi(int(hero.get("hex", 0)), move.apply_hex)
		hexed = hero.hex
	# Blocking all HP damage also blocks the attached mana drain and slow.
	var drained := mini(hero.mp, move.drain_mp) if damage > 0 and hero.hp > 0 else 0
	hero.mp -= drained
	if damage > 0 and hero.hp > 0 and move.slow > 0:
		state.change_speed(hero, "slow", move.slow)
	var rhythm_applied := ""
	if damage > 0 and hero.hp > 0 and not move.rhythm_status.is_empty():
		if state.RhythmStatuses.apply(hero, move.rhythm_status, move.status_performances):
			rhythm_applied = state.RhythmStatuses.DEFINITIONS[move.rhythm_status].name
	return {"target": actor, "amount": damage, "absorbed": absorbed, "drained": drained, "broken": broken,
		"hexed": hexed, "detonated": detonated, "hp_lost": hp_lost, "rhythm_status": rhythm_applied,
		"rhythm_remaining": int(hero.rhythm_effects.get(move.rhythm_status, 0))}

static func _tick_expose(enemy: Dictionary) -> void:
	if enemy.exposed_turns > 0:
		enemy.exposed_turns -= 1
		if enemy.exposed_turns == 0:
			enemy.exposed = 0.0
