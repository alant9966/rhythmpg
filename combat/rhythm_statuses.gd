extends RefCounted
## Counters count completed instrument performances, never wall time or menu turns.
const SHORT := {"adagio": "+20% reading time", "presto": "15% less reading time", "fogged": "Distant notes are dimmed", "tone_deaf": "Music and hit sounds muffled", "clarity": "Negative music effects blocked"}
const CODES := {"adagio": "AD", "presto": "PR", "fogged": "FG", "tone_deaf": "TD", "clarity": "CL"}
const NEGATIVE := ["presto", "fogged", "tone_deaf"]
const DEFINITIONS := {
	"adagio": {"name": "Adagio", "good": true, "icon": "slow", "description": "Slower note travel gives 20% more reading time. Hit times stay on the music."},
	"presto": {"name": "Presto", "good": false, "icon": "haste", "description": "Faster note travel gives 15% less reading time. Hit times stay on the music. Adagio replaces it."},
	"fogged": {"name": "Fogged Score", "good": false, "icon": "exposed", "description": "Distant notes are dimmed, then become fully visible near their hit time."},
	"tone_deaf": {"name": "Tone Deaf", "good": false, "icon": "charge", "description": "Music and hit sounds are muffled during this hero's performance. Timing is unchanged."},
	"clarity": {"name": "Clarity", "good": true, "icon": "shield", "description": "Clears and prevents Presto, Fogged Score, and Tone Deaf. Healing, HP potions, and Guard can help."},
}
static func apply(hero: Dictionary, id: String, performances: int = 1) -> bool:
	if id not in DEFINITIONS or hero.hp <= 0:
		return false
	var effects: Dictionary = hero.get("rhythm_effects", {}).duplicate(true)
	if id in NEGATIVE and effects.get("clarity", 0) > 0:
		return false
	if id == "clarity":
		for negative in NEGATIVE:
			effects.erase(negative)
	if id in ["adagio", "presto"]:
		effects.erase("presto" if id == "adagio" else "adagio")
	effects[id] = maxi(int(effects.get(id, 0)), clampi(performances, 1, 3))
	hero.rhythm_effects = effects
	return true
static func cleanse(hero: Dictionary) -> void:
	var effects: Dictionary = hero.get("rhythm_effects", {}).duplicate(true)
	for id in NEGATIVE:
		effects.erase(id)
	hero.rhythm_effects = effects
static func consume(hero: Dictionary) -> void:
	var effects: Dictionary = hero.get("rhythm_effects", {}).duplicate(true)
	for id in effects.keys():
		effects[id] -= 1
		if effects[id] <= 0:
			effects.erase(id)
	hero.rhythm_effects = effects
static func profile(hero: Dictionary) -> Dictionary:
	var effects: Dictionary = hero.get("rhythm_effects", {})
	var clear: bool = effects.get("clarity", 0) > 0
	var travel := 1.2 if effects.get("adagio", 0) > 0 else (.85 if not clear and effects.get("presto", 0) > 0 else 1.0)
	var names: Array[String] = []
	for id in DEFINITIONS:
		if effects.get(id, 0) > 0:
			names.append(DEFINITIONS[id].name)
	var display: Array[Dictionary] = []
	for id in DEFINITIONS:
		if effects.get(id, 0) > 0:
			display.append({"id": id, "name": DEFINITIONS[id].name, "good": DEFINITIONS[id].good, "remaining": int(effects[id]), "summary": SHORT[id]})
	return {"effects": display, "travel": travel, "fogged": not clear and effects.get("fogged", 0) > 0,
		"muffled": not clear and effects.get("tone_deaf", 0) > 0, "label": " / ".join(names)}
static func valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	if value.has("adagio") and value.has("presto"):
		return false
	if value.has("clarity") and NEGATIVE.any(func(id): return value.has(id)):
		return false
	for id in value:
		var turns = value[id]
		if id not in DEFINITIONS or not (turns is int or turns is float) or not is_finite(float(turns)) or turns != floor(turns) or turns < 1 or turns > 3:
			return false
	return true

static func changes(before: Array, party: Array, action_id: String, target: int = -1, user: int = -1) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var grants: String = {"shield": "adagio", "rally": "adagio", "heal": "clarity", "guard": "clarity"}.get(action_id, "")
	for actor in range(party.size()):
		var now: Dictionary = party[actor].get("rhythm_effects", {})
		var recipient: bool = party[actor].hp > 0 and (action_id in ["shield", "rally"] or (action_id == "heal" and actor == target) or (action_id == "guard" and actor == user))
		for id in DEFINITIONS:
			if now.has(id) and (before[actor].get(id, 0) != now[id] or (id == grants and recipient)):
				result.append({"actor": actor, "id": id, "remaining": int(now[id]), "removed": false})
			elif before[actor].has(id) and not now.has(id):
				result.append({"actor": actor, "id": id, "remaining": 0, "removed": true})
	return result
