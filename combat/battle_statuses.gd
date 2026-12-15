extends RefCounted
## Translate existing rule values into icons; no status is applied or aged here.
const Enemy = preload("res://combat/battle_enemy.gd")
const TEXTURES := {
	"shield": preload("res://assets/ui/status/shield.svg"),
	"guard": preload("res://assets/ui/status/guard.svg"),
	"haste": preload("res://assets/ui/status/haste.svg"),
	"slow": preload("res://assets/ui/status/slow.svg"),
	"burn": preload("res://assets/ui/status/burn.svg"),
	"exposed": preload("res://assets/ui/status/exposed.svg"),
	"stagger": preload("res://assets/ui/status/stagger.svg"),
	"charge": preload("res://assets/ui/status/charge.svg"),
	"fury": preload("res://assets/ui/status/fury.svg"),
	"hex": preload("res://assets/ui/status/exposed.svg"),
}

static func entries(entity: Dictionary, enemy: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if entity.hp <= 0:
		return result
	for id in preload("res://combat/rhythm_statuses.gd").DEFINITIONS:
		var remaining: int = entity.get("rhythm_effects", {}).get(id, 0)
		if remaining > 0:
			var definition: Dictionary = preload("res://combat/rhythm_statuses.gd").DEFINITIONS[id]
			var entry := _entry(definition.icon, definition.name, remaining, definition.good, definition.description + " Remaining performances: %d." % remaining)
			entry.id = id
			result.append(entry)
	if int(entity.get("hex", 0)) > 0:
		result.append(_entry("hex", "Thorn Hex", 1, false,
			"Briar Reckoning adds %d raw damage and consumes this mark. Mending Chord or an HP potion removes it; blocking all damage with a shield prevents the mark." % entity.hex))
	if int(entity.get("shield", 0)) > 0:
		result.append(_entry("shield", "Barrier" if enemy else "Shield", entity.shield, true,
			"Absorbs %d damage before HP. Burning bypasses enemy barriers." % entity.shield))
	if bool(entity.get("guard", false)):
		result.append(_entry("guard", "Guard", 1, true,
			"Reduces the next hit by %d%%. Also protects shields from Shattering Strike." % roundi(entity.guard_strength * 100)))
	for kind in ["haste", "slow"]:
		if int(entity.get(kind, 0)) > 0:
			var amount := int(entity[kind])
			var rounds := int(entity.get(kind + "_turns", 0))
			result.append(_entry(kind, kind.capitalize(), rounds, kind == "haste",
				"%s%d DEX; %d full round(s) remaining. The application round does not count." % ["+" if kind == "haste" else "−", amount, rounds]))
	if int(entity.get("burn_turns", 0)) > 0:
		result.append(_entry("burn", "Burn", entity.burn_turns, false,
			"Lose %d HP at the start of each of the next %d enemy actions, even through a barrier." % [entity.burn, entity.burn_turns]))
	if int(entity.get("exposed_turns", 0)) > 0:
		result.append(_entry("exposed", "Exposed", entity.exposed_turns, false,
			"Takes %d%% extra direct damage for %d enemy action(s)." % [roundi(entity.exposed * 100), entity.exposed_turns]))
	if int(entity.get("stagger_turns", 0)) > 0:
		result.append(_entry("stagger", "Staggered", entity.stagger_turns, false,
			"Skips the next enemy action. An already charged storm stays charged."))
	if enemy and bool(entity.get("charging", false)):
		var release: Resource = Enemy.profile(entity).charged_attack
		result.append(_entry("charge", "Charging %s" % release.title if release != null else "Charging", 1, true,
			"The next enemy response hits the entire party hard. Prepare Iron Chorus before the blast." if entity.get("encounter_id") == "king" else "The next unstaggered enemy action hits the entire party hard. Prepare Guard, shields, or Stagger."))
	if enemy and Enemy.is_furious(entity):
		var chosen := Enemy.profile(entity)
		result.append(_entry("fury", "Fury", 0, true,
			"Below %d%% HP: enemy attacks deal %d%% more raw damage." % [roundi(chosen.fury_threshold * 100), roundi((chosen.fury_multiplier - 1) * 100)]))
	return result

static func _entry(id: String, title: String, amount: int, beneficial: bool, description: String) -> Dictionary:
	return {"id": id, "title": title, "texture": TEXTURES[id], "amount": str(amount) if amount > 0 else "",
		"color": Color("8fb9a2") if beneficial else Color("d19085"), "tooltip": title + "\n" + description}
