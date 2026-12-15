extends RefCounted
const Rules = preload("res://combat/battle_state.gd")

## Use only moves available in the actual early encounters, including limited shared items.
static func simulate(id: String, accuracy: float) -> Dictionary:
	var state := Rules.new()
	state.encounter_id = id
	state.reset()
	var rounds := 0
	while state.outcome.is_empty() and rounds < 40:
		for actor in range(state.party.size()):
			if state.party[actor].hp <= 0:
				continue
			state.turn_cursor = actor
			var weakest := 0
			for other in range(state.party.size()):
				if float(state.party[other].hp) / state.party[other].max_hp < float(state.party[weakest].hp) / state.party[weakest].max_hp:
					weakest = other
			var target := -1
			var action: Dictionary = state.action_for(actor, "attack")
			if state.party[weakest].hp <= 0 and state.available_item("tonic") > 0:
				action = state.action_for(actor, "tonic")
				target = weakest
			elif actor == 1 and state.is_action_unlocked(actor, "heal") and state.party[actor].mp >= 7 and state.party[weakest].hp > 0 and (state.party[weakest].hp < state.party[weakest].max_hp * 0.7 or state.party[weakest].hex > 0):
				action = state.action_for(actor, "heal")
				target = weakest
			elif state.party[weakest].hp < state.party[weakest].max_hp * 0.35 and state.available_item("tonic") > 0:
				action = state.action_for(actor, "tonic")
				target = weakest
			elif actor == 0 and state.is_action_unlocked(actor, "shield") and state.party[actor].mp >= 4 and state.intent().target == -1:
				action = state.action_for(actor, "shield")
			elif actor == 2 and state.is_action_unlocked(actor, "rally") and state.party[actor].mp >= 6 and (state.party[1].mp < 14 or state.party[0].mp < 8 or state.party.any(func(hero): return hero.slow > 0)):
				action = state.action_for(actor, "rally")
			elif actor == 2 and state.party[1].hp > 0 and state.party[1].mp < 7 and state.available_item("ether") > 0:
				action = state.action_for(actor, "ether")
				target = 1
			elif actor == 0 and state.is_action_unlocked(actor, "rend") and state.party[0].mp >= 10:
				action = state.action_for(actor, "rend")
			if not state.queue_action(actor, action, target):
				return {"outcome": "invalid plan", "rounds": rounds, "actor": actor, "action": action.id, "target": target}
		if not state.begin_resolution():
			break
		while state.outcome.is_empty():
			var entry := state.take_next_action()
			if entry.is_empty():
				break
			if entry.actor == state.party.size():
				state.apply_enemy()
			else:
				var action: Dictionary = state.action_for(entry.actor, entry.action_id)
				state.apply_player(entry.actor, action, entry.target, accuracy)
		rounds += 1
		state.finish_round()
	return {"outcome": state.outcome, "rounds": rounds, "party_hp": state.party.map(func(hero): return hero.hp), "enemy_hp": state.enemy.hp}
