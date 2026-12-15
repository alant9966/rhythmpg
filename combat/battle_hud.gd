extends Control
## Owns HUD presentation state and health-bar interpolation, not combat rules.
const View = preload("res://combat/battle_hud_view.gd")
const TurnOrder = preload("res://combat/battle_turn_order.gd")
const Details = preload("res://combat/battle_menu_details.gd")
const Statuses = preload("res://combat/battle_statuses.gd")
const StatusRow = preload("res://combat/battle_status_row.gd")
@export var actor_ring_color := Color(0.77, 0.68, 0.48, 0.9)
@export_range(1.0, 6.0, 0.5) var actor_ring_width := 3.5
@export_range(0.05, 0.5, 0.01) var actor_ring_fade_seconds := 0.16
var actor_ring_opacity := 1.0
@onready var shell: Node = get_node("/root/GameShell")
@onready var feedback: Control = $Feedback
@onready var turn_order: TurnOrder = $TurnOrder
@onready var details: Details = $MenuDetails
@onready var enemy_statuses: StatusRow = $EnemyStatuses
@onready var party_statuses: Array[Node] = [$RowanStatuses, $LyraStatuses, $MaroStatuses]
@onready var active_highlight: Panel = $ActiveCharacterHighlight
@onready var _highlight_origin: Vector2 = active_highlight.position
var menu_page := "main"
var menu_heading := ""
var battle: BattleState
var heroes: Array[Node2D] = []
var resonance: Array[float] = []
var phase := "select"
var banner := ""
var description := ""
var displayed_enemy_hp := 0.0
var displayed_party_hp: Array[float] = []

# Give the display access to the encounter, actor portraits, and shared rhythm scores.
func configure(state: BattleState, actors: Array[Node2D], scores: Array[float]) -> void:
	battle = state
	heroes = actors
	# The controller updates this shared array when performances finish.
	resonance = scores
	snap_health()

func set_description(message: String) -> void:
	description = message
	queue_redraw()

# Keep the existing party cards on main/target pages; nested pages use the text panel.
func set_menu_page(page: String, heading: String) -> void:
	menu_page = page
	menu_heading = heading
	_sync_portraits()
	_refresh_statuses()
	queue_redraw()

func shows_party_cards() -> bool:
	return menu_page not in ["skills", "stats", "items", "equipment"] and not details.visible

# Only selection needs a ground marker. During its fade, follow the actual feet,
# including camera movement and actor animation, instead of the stored rest position.
func wants_actor_ring() -> bool:
	return battle != null and phase in ["select", "target"] and battle.outcome.is_empty() and battle.turn_cursor >= 0 and battle.turn_cursor < battle.party.size() and battle.party[battle.turn_cursor].hp > 0

func actor_ring_position() -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * heroes[battle.turn_cursor].get_global_transform_with_canvas().origin

func _sync_portraits() -> void:
	for index in range(3):
		get_node("Portrait%d" % index).visible = shows_party_cards() and battle != null and index < battle.party.size()
	# Follow the authored portrait positions so the frame stays aligned with each card.
	var actor: int = battle.turn_cursor if battle != null else -1
	active_highlight.visible = shows_party_cards() and battle != null and actor >= 0 and actor < battle.party.size() and battle.outcome.is_empty() and battle.party[actor].hp > 0
	if active_highlight.visible:
		var portrait: TextureRect = get_node("Portrait%d" % actor)
		active_highlight.position = _highlight_origin + portrait.position - $Portrait0.position

# Status duration comes from the rules. The HUD only changes icon contents and visibility.
func _refresh_statuses() -> void:
	if battle == null:
		return
	enemy_statuses.refresh(Statuses.entries(battle.enemy, true))
	enemy_statuses.visible = battle.outcome.is_empty()
	for index in range(party_statuses.size()):
		if index >= battle.party.size():
			party_statuses[index].hide()
			continue
		party_statuses[index].refresh(Statuses.entries(battle.party[index]))
		# Ally target buttons use this same strip of card space.
		party_statuses[index].visible = shows_party_cards() and menu_page != "target" and phase != "target" and battle.outcome.is_empty()

# Set displayed health straight to the real values when starting or loading a battle.
func snap_health() -> void:
	actor_ring_opacity = 1.0 if wants_actor_ring() else 0.0
	displayed_enemy_hp = float(battle.enemy.hp)
	displayed_party_hp.clear()
	for hero in battle.party:
		displayed_party_hp.append(float(hero.hp))
	# Loading and restarting should place icons immediately, without an old swap.
	turn_order.refresh(battle, false)
	_refresh_statuses()
	queue_redraw()

# Ease the drawn health bars toward the real HP. This animation never changes actual health.
func _process(delta: float) -> void:
	if battle == null:
		return
	actor_ring_opacity = move_toward(actor_ring_opacity, 1.0 if wants_actor_ring() else 0.0, delta / actor_ring_fade_seconds)
	turn_order.refresh(battle)
	_sync_portraits()
	_refresh_statuses()
	displayed_enemy_hp = lerpf(displayed_enemy_hp, float(battle.enemy.hp), minf(1, delta * 10))
	for index in range(battle.party.size()):
		displayed_party_hp[index] = lerpf(displayed_party_hp[index], float(battle.party[index].hp), minf(1, delta * 12))
	queue_redraw()

func _draw() -> void:
	if battle != null:
		View.draw(self)

func show_detail(entry: Dictionary) -> void:
	details.show_entry(entry)
	_sync_portraits()
	_refresh_statuses()
	queue_redraw()
