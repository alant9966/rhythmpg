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
	if action.id == "joint":
		return {"title": "Joint Finale", "meta": "30 PARTY CHARGE   /   TEAM ATTACK   /   ADVANCED RELAY",
			"description": "Combine guitar, piano, and drums into one decisive strike.",
			"summary": "[b]Party charge:[/b]  %d / %d\n[b]Damage:[/b]  Up to 500, using the average of all three scores.\n[b]Effects:[/b]  Shatters barriers. Perfect: staggers the enemy.\n[b]Use:[/b]  Rowan's action; all three heroes must be standing." % [state.joint_charge, state.JOINT_COST]}
	var purpose: String = {"attack": "A reliable, free attack. Better timing deals more damage.", "rend": "Break the enemy's rhythm with a forceful guitar riff.", "flame": "Unleash a fiery piano phrase against the enemy.", "thunder": "Deliver a thunderous drum roll that can interrupt the enemy.", "shield": "Protect every standing ally with a musical barrier.", "heal": "Restore one standing ally and cleanse harmful effects.", "rally": "Replenish party energy and help allies act sooner.", "guard": "Prepare a defensive stance and recover energy."}.get(action.id, action.name)
	var effect: String = {"attack": "Perfect: damage x1.5.", "rend": "Up to -4 enemy DEX for 2 rounds. Perfect: +25% damage taken.", "flame": "Perfect: burn for 18 HP on each of 2 enemy turns.", "thunder": "Perfect: stagger, skipping the next enemy action.", "shield": "Up to 34 shield HP per ally. Perfect: 51 shield HP.", "heal": "Up to 80 HP restored; cleanses Thorn Hex. Perfect: +6 MP.", "rally": "Up to +4 MP and +4 DEX per ally. Perfect: +20 HP.", "guard": "Up to 75% next-hit reduction and +4 MP. Perfect: block and +8 MP."}.get(action.id, "")
	var rhythm := SkillRhythm.for_action(action)
	var summary := "[b]MP cost:[/b]  %d      [b]Rhythm:[/b]  %s / %d beats\n" % [action.cost, rhythm.title, rhythm.beats]
	if action.target == "enemy":
		summary += "[b]Damage:[/b]  Up to %d; perfect %d. Scales with accuracy.\n" % [state.damage_for(actor, action, .99), state.damage_for(actor, action, 1.0)]
	else:
		summary += "[b]Damage:[/b]  Support skill\n"
	summary += "[b]Effects:[/b]  %s" % effect
	var music := ""
	if action.id == "shield" and state.progression_stage() >= 2: music = "Adagio / 1 performance / more reading time"
	if action.id == "rally" and state.progression_stage() >= 3: music = "Adagio / 2 performances / more reading time"
	if action.id == "heal" and state.progression_stage() >= 3: music = "Clarity / 2 performances / clears and blocks music debuffs"
	if action.id == "guard" and state.progression_stage() >= 4: music = "Clarity / 1 performance / clears and blocks music debuffs"
	if not music.is_empty(): summary += "\n[color=#a5e6c5][b]Music effect:[/b]  %s[/color]" % music
	return {"title": action.name, "meta": "%s   /   %s" % [_target_name(action.target).to_upper(), "FREE" if action.cost == 0 else "%d MP" % action.cost], "description": purpose, "summary": summary}

static func stats(state: BattleState, actor: int) -> Dictionary:
	var hero: Dictionary = state.party[actor]
	var values := [
		"HP:  %d / %d" % [hero.hp, hero.max_hp],
		"MP:  %d / %d" % [hero.mp, hero.max_mp],
		"DEF:  %d" % hero.defense,
		"STR:  %d" % hero.strength,
		"INT:  %d" % hero.intelligence,
		"LUK:  %d" % hero.luck,
		"DEX:  %d  (base %d)" % [state.effective_speed(actor), hero.dexterity],
	]
	# A RichTextLabel table keeps the stat columns aligned as values change.
	var summary := "[table=3]"
	for value in values:
		summary += "[cell]%s[/cell]" % value
	summary += "[/table]\n[color=#aaa595]STR, INT and LUK are display-only; their bonuses are not active yet.[/color]"
	return {"title": "%s - %s" % [hero.name, hero.job], "meta": "PARTY RECORD",
		"description": "DEF reduces incoming damage. DEX determines action order.", "summary": summary}

static func item(state: BattleState, action: Dictionary) -> Dictionary:
	var hp: bool = action.id == "tonic"
	return {"title": action.name, "meta": "CONSUMABLE   /   ONE ALLY   /   NO RHYTHM CHALLENGE",
		"description": "Restore health, revive, and cleanse an ally." if hp else "Restore energy to a standing ally.",
		"summary": "[b]Effect:[/b]  %s\n[b]Party supply:[/b]  %d available / %d total\n[b]Use:[/b]  Uses this character's action." % ["Restore 65 HP, or revive with 55 HP. Clears Thorn Hex and negative music effects." if hp else "Restore 12 MP. Cannot revive.", state.available_item(action.id), state.item_count(action.id)]}

static func equipment(actor: int) -> Array:
	return LOADOUTS[actor]

static func equipment_details(piece: Resource) -> Dictionary:
	var bonuses: PackedStringArray = []
	for pair in [["DEF", "defense"], ["STR", "strength"], ["INT", "intelligence"], ["LUK", "luck"], ["DEX", "dexterity"]]:
		var amount := int(piece.get(pair[1]))
		if amount != 0:
			bonuses.append("%s:  %+d" % [pair[0], amount])
	return {"title": piece.title, "meta": "EQUIPMENT   /   " + piece.slot.to_upper(), "description": piece.description,
		"summary": "[b]Slot:[/b]  %s\n[b]Listed bonuses:[/b]  %s\n[color=#aaa595]Loadout preview only. Listed bonuses are not active; equipment cannot be changed.[/color]" % [piece.slot, "     ".join(bonuses)]}

static func _target_name(target: String) -> String:
	return {"enemy": "Enemy", "party": "All living allies", "ally": "One ally", "self": "Self"}.get(target, target)
