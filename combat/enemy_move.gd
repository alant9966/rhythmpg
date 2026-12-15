extends Resource
## A charging foe may leave an opening before its release.
@export_range(0.0, 1.0) var self_expose := 0.0
## One editable enemy move. Power is raw damage before the target's DEF.
@export var id := "cleave"
@export var title := "Heavy Cleave"
@export_multiline var description := ""
@export_enum("attack", "barrier", "charge", "heal") var kind := "attack"
@export_enum("rotate", "highest_mp", "lowest_hp", "highest_hp", "all", "self") var target_mode := "rotate"
@export var power := 55
@export var use_base_attack := false
@export var drain_mp := 0
@export var slow := 0
@export var break_shields := false
@export_range(0, 1000) var barrier_hp := 0
@export var apply_hex := 0
@export var detonate_hex := false
@export_range(0.0, 1.0) var lifesteal := 0.0
@export var heal_hp := 0
@export var cleanse_burn := false
@export var magical := false

@export var execution_bonus := 0
@export var recoil := 0
@export var vfx := ""

@export var rhythm_status := ""
@export_range(1, 3) var status_performances := 1
