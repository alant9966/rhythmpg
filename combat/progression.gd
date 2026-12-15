extends RefCounted
## Encounter stages, not experience points. Later areas select COMPLETE to open the full kits.
const TUTORIAL := 1
const GROWING := 2
const ENSEMBLE := 3
const COMPLETE := 4
const SUPPORT := ["shield", "heal", "rally"]

static func party_size(stage: int) -> int:
	return clampi(stage, 1, 3)

static func unlocked(stage: int, actor: int, action_id: String) -> bool:
	if actor < 0 or actor >= party_size(stage):
		return false
	if action_id in ["attack", "tonic", "ether"]:
		return true
	if stage >= COMPLETE:
		return true
	# Rowan: attack -> protection -> rend. Lyra: attack -> healing -> flame.
	# Maro joins in area three with attack and rally, then learns thunder later.
	if action_id == SUPPORT[actor]:
		return stage >= (2 if actor == 0 else 3)
	return stage >= ENSEMBLE and actor == 0 and action_id == "rend"
