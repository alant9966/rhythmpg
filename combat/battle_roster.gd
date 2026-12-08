extends Node2D
## Actor membership and rest poses; the rules remain in BattleState.
const Actor = preload("res://combat/battle_actor.gd")
@onready var party: Array[Node2D] = [$Rowan, $Lyra, $Maro]
@onready var enemy: Node2D = $Warden

# Match each actor's resting pose to the rules: fallen, guarding, or idle.
func update_poses(state: BattleState) -> void:
	for index in range(party.size()):
		party[index].visible = index < state.party.size()
	for index in range(state.party.size()):
		party[index].dead = state.party[index].hp <= 0
		party[index].play(Actor.Motion.DEFEAT if party[index].dead else (Actor.Motion.GUARD if state.party[index].guard else Actor.Motion.IDLE))
	enemy.dead = state.enemy.hp <= 0
	enemy.play(Actor.Motion.DEFEAT if enemy.dead else Actor.Motion.IDLE)

# Return every actor to its editor position and remove leftover hit flashes.
func reset_positions() -> void:
	for actor in party + [enemy]:
		actor.position = actor.ground
		actor.flash = 0.0

# Only surviving allies take the victory pose.
func celebrate(state: BattleState) -> void:
	for index in range(state.party.size()):
		if state.party[index].hp > 0:
			party[index].play(Actor.Motion.VICTORY)
