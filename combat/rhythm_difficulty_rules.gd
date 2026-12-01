extends Resource
## Choose tiers by skill cost/power, with explicit exceptions for support or signature skills.
@export var simple: Resource
@export var standard: Resource
@export var advanced: Resource
@export var standard_mp_cost := 4
@export var advanced_mp_cost := 8
@export var advanced_power := 40
@export var simple_actions: PackedStringArray = ["attack", "guard"]
@export var advanced_actions: PackedStringArray = ["rally"]
