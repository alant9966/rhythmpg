extends RefCounted
## Encounter stages, not experience points. Later areas select COMPLETE to open the full kits.
const TUTORIAL := 1
const GROWING := 2
const COMPLETE := 3
const SUPPORT := ["shield", "heal", "rally"]

static func party_size(stage: int) -> int:
	return 2 if stage == TUTORIAL else 3

static func unlocked(stage: int, actor: int, action_id: String) -> bool:
	if actor < 0 or actor >= party_size(stage):
		return false
	if action_id in ["attack", "tonic", "ether"]:
		return true
	if stage >= COMPLETE:
		return true
	return stage == GROWING and action_id == SUPPORT[actor]
