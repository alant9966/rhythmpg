extends RefCounted
## Enemy decisions and effects. Presentation consumes the returned event separately.
static var encounter: Resource = preload("res://combat/warden_encounter.tres")

static func starting_stats() -> Dictionary:
	assert(not encounter.rotation.is_empty() and encounter.charged_attack != null, "Assign the enemy rotation and charged move in warden_encounter.tres.")
	return {"name": "The Hollow Warden", "hp": encounter.maximum_hp, "max_hp": encounter.maximum_hp,
		"attack": encounter.attack, "defense": encounter.defense, "resist": encounter.resistance,
		"dexterity": encounter.dexterity, "burn": 0, "burn_turns": 0, "exposed": 0.0,
		"exposed_turns": 0, "stagger_turns": 0, "shield": 0, "charging": false}

static func is_furious(enemy: Dictionary) -> bool:
	return enemy.hp > 0 and float(enemy.hp) / float(enemy.max_hp) <= encounter.fury_threshold

# A stored charge survives a stagger and overrides the normal rotation.
static func intent(state: RefCounted) -> Dictionary:
	if state.enemy.stagger_turns > 0:
		return {"id": "stagger", "name": "Staggered", "target": -2, "kind": "skip", "description": "The Warden will skip its response."}
	var move: Resource = encounter.charged_attack if state.enemy.charging else encounter.rotation[(state.round_number - 1) % encounter.rotation.size()]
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
	var event := {"id": "enemy", "hits": [], "burn": 0, "name": "", "staggered": false, "barrier": 0, "charging": false}
	# Lingering fire bypasses Ironbark; a burn kill prevents any further enemy effects.
	if enemy.burn_turns > 0:
		event.burn = enemy.burn
		enemy.hp = maxi(0, enemy.hp - enemy.burn)
		enemy.burn_turns -= 1
		state._check_outcome()
		if not state.outcome.is_empty():
			state.last_event = "The Warden falls to the lingering flame."
			return event
	if enemy.stagger_turns > 0:
		enemy.stagger_turns -= 1
		event.staggered = true
		event.name = "STAGGERED"
		state.last_event = "Thunder Roll staggered the Warden — its response is skipped."
		_tick_expose(enemy)
		return event
	var next := intent(state)
	var move: Resource = next.move
	event.name = next.name
	match move.kind:
		"barrier":
			enemy.shield = maxi(enemy.shield, move.barrier_hp)
			event.barrier = enemy.shield
			state.last_event = "Ironbark Ward raises a %d HP barrier. Burning bypasses it." % enemy.shield
		"charge":
			enemy.charging = true
			event.charging = true
			state.last_event = "The Warden gathers a storm. Guard or stagger its next action!"
		_:
			if next.id == "cataclysm":
				enemy.charging = false
			for actor in range(state.party.size()):
				if state.party[actor].hp > 0 and (next.target == -1 or next.target == actor):
					event.hits.append(_hit(state, actor, move))
			state.last_event = str(next.name) + " crashes through the clearing."
	_tick_expose(enemy)
	state._check_outcome()
	return event

static func _hit(state: RefCounted, actor: int, move: Resource) -> Dictionary:
	var hero: Dictionary = state.party[actor]
	var raw: int = state.enemy.attack if move.use_base_attack else move.power
	if is_furious(state.enemy):
		raw = roundi(raw * encounter.fury_multiplier)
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
	hero.hp = maxi(0, hero.hp - damage)
	# Blocking all HP damage also blocks the attached mana drain and slow.
	var drained := mini(hero.mp, move.drain_mp) if damage > 0 and hero.hp > 0 else 0
	hero.mp -= drained
	if damage > 0 and hero.hp > 0 and move.slow > 0:
		state.change_speed(hero, "slow", move.slow)
	return {"target": actor, "amount": damage, "absorbed": absorbed, "drained": drained, "broken": broken}

static func _tick_expose(enemy: Dictionary) -> void:
	if enemy.exposed_turns > 0:
		enemy.exposed_turns -= 1
		if enemy.exposed_turns == 0:
			enemy.exposed = 0.0
