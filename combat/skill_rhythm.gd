extends RefCounted
## Shared skill-to-rhythm selection for combat and its menu preview; no battle state is changed.
static var rules: Resource = preload("res://combat/rhythm_profiles/rules.tres")
const Timing = preload("res://rhythm/rhythm_timing.gd")

static func for_action(action: Dictionary) -> Resource:
	var id := str(action.get("id", ""))
	if id in ["tonic", "ether"]:
		return null # Consumables never start an instrument challenge.
	if action.get("rhythm_tier", "") in ["simple", "standard", "advanced"]:
		return for_tier(action.rhythm_tier)
	if id in rules.simple_actions:
		return rules.simple
	if id in rules.advanced_actions or int(action.get("cost", 0)) >= rules.advanced_mp_cost or int(action.get("power", 0)) >= rules.advanced_power:
		return rules.advanced
	if int(action.get("cost", 0)) >= rules.standard_mp_cost:
		return rules.standard
	return rules.simple

static func for_tier(key: String) -> Resource:
	assert(key in ["simple", "standard", "advanced"], "Choose a valid combat rhythm tier.")
	return rules.get(key) as Resource

static func tempo_scale(profile: Resource) -> float:
	return float(profile.bpm) / 120.0

static func lead_seconds(profile: Resource) -> float:
	return Timing.SOURCE_PICKUP / tempo_scale(profile)

static func end_seconds(profile: Resource) -> float:
	return lead_seconds(profile) + profile.beats * 60.0 / profile.bpm
