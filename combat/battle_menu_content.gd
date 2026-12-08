extends RefCounted
## Builds plain description data, separate from menu navigation and combat effects.
const SkillRhythm = preload("res://combat/skill_rhythm.gd")
const LOADOUTS := [
	[
		preload("res://combat/equipment/bronze_blade.tres"),
		preload("res://combat/equipment/bronze_helm.tres"),
		preload("res://combat/equipment/leather_coat.tres"),
	],
	[
		preload("res://combat/equipment/ash_staff.tres"),
		preload("res://combat/equipment/linen_hood.tres"),
		preload("res://combat/equipment/travel_robe.tres"),
	],
	[
		preload("res://combat/equipment/oak_mallets.tres"),
		preload("res://combat/equipment/padded_cap.tres"),
		preload("res://combat/equipment/festival_coat.tres"),
	],
]

static func skill(state: BattleState, actor: int, action: Dictionary) -> Dictionary:
	var effect := ""
	match action.id:
		"attack": effect = "Perfect: damage ×1.5."
		"rend": effect = "Slow: up to −4 DEX for 2 rounds. Perfect: +25% damage taken for 2 enemy turns."
		"flame": effect = "Perfect: burn for 18 HP on each of 2 enemy turns."
		"thunder": effect = "Perfect: stagger, skipping the next enemy action."
		"shield": effect = "Up to 34 shield HP per living ally. Perfect: 51 shield HP."
		"heal": effect = "Up to 80 HP restored and Thorn Hex cleansed. Perfect: also restore 6 MP."
		"rally": effect = "Up to 4 MP and +4 DEX for 2 rounds per living ally. Perfect: also heal 20 HP each."
		"guard": effect = "Up to 75% next-hit reduction and 4 MP. Perfect: full block and 8 MP."
	var damage := "Support skill"
	if action.target == "enemy":
		damage = "%d–%d damage at 1–99%%; perfect: %d" % [
			state.damage_for(actor, action, 0.01),
			state.damage_for(actor, action, 0.99),
			state.damage_for(actor, action, 1.0),
		]
	var rhythm := SkillRhythm.for_action(action)
	var summary := "[b]MP cost[/b]  %d     [b]Target[/b]  %s     [b]Rhythm[/b]  %s / %d beats · BGM tempo\n" % [action.cost, _target_name(action.target), rhythm.title, rhythm.beats]
	summary += "[b]Damage[/b]  %s\n[b]Effects[/b]  %s\n" % [damage, effect]
	summary += "[color=#aaa595]0% accuracy has no effect. MP is still spent.[/color]"
	return {"title": action.name, "description": action.description, "summary": summary}

static func stats(state: BattleState, actor: int) -> Dictionary:
	var hero: Dictionary = state.party[actor]
	var values := [
		"HP  %d / %d" % [hero.hp, hero.max_hp],
		"MP  %d / %d" % [hero.mp, hero.max_mp],
		"DEF  %d" % hero.defense,
		"STR  %d" % hero.strength,
		"INT  %d" % hero.intelligence,
		"LUK  %d" % hero.luck,
		"DEX  %d  (base %d)" % [state.effective_speed(actor), hero.dexterity],
	]
	# A RichTextLabel table keeps the stat columns aligned as values change.
	var summary := "[table=3]"
	for value in values:
		summary += "[cell]%s[/cell]" % value
	summary += "[/table]\n[color=#aaa595]Future effects: STR → melee damage · INT → magic damage · LUK → EXP and loot.\n"
	summary += "These three stats are display-only for now.[/color]"
	return {"title": "%s · %s" % [hero.name, hero.job],
		"description": "DEF reduces incoming damage. DEX determines action order, including haste and slow.",
		"summary": summary}

static func item(state: BattleState, action: Dictionary) -> Dictionary:
	var effect := "Restore 65 HP; fallen allies revive with 55 HP." if action.id == "tonic" else "Restore 12 MP to a living ally. Cannot revive."
	return {"title": action.name, "description": action.description,
		"summary": "[b]Effect[/b]  %s\n[b]Party supply[/b]  %d available / %d total\n[b]Use[/b]  Select an ally. Uses this character's action; no rhythm challenge." % [effect, state.available_item(action.id), state.item_count(action.id)]}

static func equipment(actor: int) -> Array:
	return LOADOUTS[actor]

static func equipment_details(piece: Resource) -> Dictionary:
	var bonuses: PackedStringArray = []
	for pair in [["DEF", "defense"], ["STR", "strength"], ["INT", "intelligence"], ["LUK", "luck"], ["DEX", "dexterity"]]:
		var amount := int(piece.get(pair[1]))
		if amount != 0:
			bonuses.append("%s  %+d" % [pair[0], amount])
	return {"title": piece.title, "description": piece.description,
		"summary": "[b]Slot[/b]  %s\n[b]Listed bonuses[/b]  %s\n[color=#aaa595]Default loadout preview. Bonuses are not applied; changing equipment is not available yet.[/color]" % [piece.slot, "     ".join(bonuses)]}

static func _target_name(target: String) -> String:
	return {"enemy": "Enemy", "party": "All living allies", "ally": "One ally", "self": "Self"}.get(target, target)
