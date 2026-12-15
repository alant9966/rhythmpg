extends RefCounted
## Deterministic sample players for balance checks; this is not enemy AI or game input.
const Rules = preload("res://combat/battle_state.gd")

static func simulate(accuracy: float, strategic: bool, encounter_id: String = "warden") -> Dictionary:
	var state := Rules.new()
	state.encounter_id = encounter_id
	state.reset()
	var rounds := 0
	var actions: Dictionary = {}
	while state.outcome.is_empty() and rounds < 30:
		for actor in range(state.party.size()):
			if state.party[actor].hp <= 0:
				continue
			state.turn_cursor = actor
			var choice := choose(state, actor) if strategic else {"index": 0, "target": -1}
			var action: Dictionary = state.actions(actor)[choice.index]
			state.queue_action(actor, action, choice.target)
		if not state.begin_resolution():
			break
		while state.outcome.is_empty():
			var entry: Dictionary = state.take_next_action()
			if entry.is_empty():
				break
			if entry.actor == state.party.size():
				state.apply_enemy()
			else:
				var action: Dictionary = state.action_for(entry.actor, entry.action_id)
				var event: Dictionary = state.apply_player(entry.actor, action, entry.target, accuracy)
				if not event.is_empty():
					actions[action.id] = int(actions.get(action.id, 0)) + 1
		rounds += 1
		state.finish_round()
	var health := 0
	for hero in state.party:
		health += int(hero.hp)
	return {"outcome": state.outcome, "rounds": rounds, "party_hp": health, "enemy_hp": state.enemy.hp, "actions": actions}

static func choose(state: BattleState, actor: int) -> Dictionary:
	var hero: Dictionary = state.party[actor]
	var weakest := actor
	for index in range(state.party.size()):
		if float(state.party[index].hp) / state.party[index].max_hp < float(state.party[weakest].hp) / state.party[weakest].max_hp:
			weakest = index
	# Spend shared consumables deliberately, including a revival when needed.
	if state.party[weakest].hp <= 0 and state.available_item("tonic") > 0:
		return {"index": 4, "target": weakest}
	if state.party[weakest].hp <= 0:
		weakest = actor
		for index in range(state.party.size()):
			if state.party[index].hp > 0 and float(state.party[index].hp) / state.party[index].max_hp < float(state.party[weakest].hp) / state.party[weakest].max_hp:
				weakest = index
	if actor == 0 and state.joint_ready() and not state.enemy.charging:
		return {"index": 6, "target": -1}
	if state.enemy.charging:
		return {"index": 3, "target": -1}
	if actor != 1 and state.party[1].mp < 7 and state.available_item("ether") > 0:
		return {"index": 5, "target": 1}
	if float(state.party[weakest].hp) / state.party[weakest].max_hp < 0.35 and state.available_item("tonic") > 0:
		return {"index": 4, "target": weakest}
	if actor == 0:
		if state.intent().id == "wave" and hero.mp >= 4:
			return {"index": 2, "target": -1}
		return {"index": 1 if hero.mp >= 6 else 0, "target": -1}
	if actor == 1:
		if float(state.party[weakest].hp) / state.party[weakest].max_hp < 0.65 and hero.mp >= 7:
			return {"index": 2, "target": weakest}
		return {"index": 1 if hero.mp >= 8 else 0, "target": -1}
	if (state.party[0].mp < 8 or state.party[1].mp < 12) and hero.mp >= 6:
		return {"index": 2, "target": -1}
	return {"index": 1 if hero.mp >= 14 else 0, "target": -1}
