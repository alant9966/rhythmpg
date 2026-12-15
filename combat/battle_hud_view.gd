extends RefCounted

## A restrained battle menu: serif names, compact command list, and a party ledger.
const BODY = preload("res://ui/clear_font.tres")
const DISPLAY = preload("res://ui/display_font.tres")
const INK := Color("eee7d7")
const MUTED := Color("aaa595")
const BRASS := Color("c5ae7b")
const LINE := Color("5c5646")
const HEALTH := Color("9ba982")
const MAGIC := Color("96a6bb")

static func text(view: Control, value: String, at: Vector2, px: int = 16, color: Color = INK, display: bool = false) -> void:
	view.draw_string(DISPLAY if display else BODY, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

static func right(view: Control, value: String, at: Vector2, width: float, px: int = 16, color: Color = INK) -> void:
	view.draw_string(BODY, at, value, HORIZONTAL_ALIGNMENT_RIGHT, width, px, color)

static func line(view: Control, a: Vector2, z: Vector2, color: Color = LINE) -> void:
	view.draw_line(a, z, color, 1)

static func bar(view: Control, area: Rect2, ratio: float, color: Color) -> void:
	view.draw_rect(area, Color("38392f"))
	view.draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(ratio, 0, 1), area.size.y)), color)

static func diamond(view: Control, at: Vector2, radius: float, color: Color) -> void:
	view.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(0, radius), at + Vector2(-radius, 0)]), color)

# Paint the battle information from the HUD's data. Buttons and combat decisions live elsewhere.
static func draw(view: Control) -> void:
	var c: Control = view

	c.draw_rect(Rect2(0, 0, 1200, 75), Color(0.065, 0.065, 0.055, 0.87))
	text(view, "The Hollow Passage", Vector2(35, 40), 28, INK, true)
	text(view, "Final Reckoning" if view.battle.encounter_id == "executioner" else "Ashen King" if view.battle.encounter_id == "king" else "Thorn Witch" if view.battle.encounter_id == "witch" else "Woodland Sentinel", Vector2(37, 61), 13, MUTED)
	text(view, "Round %d" % view.battle.round_number, Vector2(716, 41), 21, BRASS, true)
	line(view, Vector2(35, 74), Vector2(1165, 74), Color(0.77, 0.68, 0.48, 0.4))

	# Enemy identity stays small enough to leave the painted stage visible.
	c.draw_rect(Rect2(28, 110, 318, 90), Color(0.065, 0.065, 0.055, 0.84))
	line(view, Vector2(28, 111), Vector2(346, 111), BRASS)
	text(view, view.battle.enemy.name, Vector2(43, 145), 24, INK, true)
	text(view, "Executioner" if view.battle.encounter_id == "executioner" else "Pyre Sovereign" if view.battle.encounter_id == "king" else "Hexweaver" if view.battle.encounter_id == "witch" else "Sentinel", Vector2(44, 168), 13, MUTED)
	right(view, "%d / %d" % [view.battle.enemy.hp, view.battle.enemy.max_hp], Vector2(196, 168), 134, 14)
	bar(view, Rect2(44, 181, 286, 5), view.displayed_enemy_hp / view.battle.enemy.max_hp, Color("a66f58"))

	if view.actor_ring_opacity > 0 and view.battle.turn_cursor >= 0 and view.battle.turn_cursor < view.heroes.size():
		c.draw_set_transform(view.actor_ring_position(), 0, Vector2(1, 0.27))
		c.draw_circle(Vector2.ZERO, 49, Color(view.actor_ring_color, 0.07 * view.actor_ring_opacity))
		c.draw_arc(Vector2.ZERO, 49, 0, TAU, 64, Color(view.actor_ring_color, view.actor_ring_color.a * view.actor_ring_opacity), view.actor_ring_width)
		c.draw_set_transform(Vector2.ZERO)

	# One continuous lower menu, instead of three boxed status dashboards.
	c.draw_rect(Rect2(0, 532, 1200, 268), Color("191a17"))
	line(view, Vector2(28, 533), Vector2(1172, 533), BRASS)
	line(view, Vector2(352, 553), Vector2(352, 748))
	var actor: int = mini(view.battle.turn_cursor, view.battle.party.size() - 1)
	var heading: String = "Choose an ally" if view.phase == "target" else str(view.battle.party[actor].name)
	if not view.menu_heading.is_empty() and view.phase in ["select", "target"]:
		heading = view.menu_heading
	text(view, heading, Vector2(47, 574), 27, INK, true)

	if view.phase not in ["select", "target"]:
		var phase_label: String = {"rhythm": "Performing", "victory": "Victory", "defeat": "Defeat"}.get(view.phase, "Resolving")
		text(view, phase_label, Vector2(52, 615), 14, MUTED)
		c.draw_multiline_string(DISPLAY, Vector2(51, 648), view.banner, HORIZONTAL_ALIGNMENT_LEFT, 268, 22, 3, INK)

	if view.shows_party_cards():
		for index in range(view.battle.party.size()):
			hero(view, index)

	line(view, Vector2(28, 758), Vector2(1172, 758))
	text(view, view.shell.key_name("back") + "  Back" if view.phase in ["select", "target"] else "Esc  Menu", Vector2(45, 784), 14, MUTED)
	var detail: String = view.description if view.phase in ["select", "target"] else view.battle.last_event
	c.draw_multiline_string(BODY, Vector2(382, 774), detail, HORIZONTAL_ALIGNMENT_LEFT, 777, 14, 2, MUTED)

	if view.phase in ["resolve", "enemy"]:
		c.draw_rect(Rect2(402, 482, 396, 38), Color(0.065, 0.065, 0.055, 0.9))
		c.draw_string(DISPLAY, Vector2(412, 509), view.banner, HORIZONTAL_ALIGNMENT_CENTER, 376, 22, INK)

	# The victory pose leads directly to the map; the modal results card is defeat-only.
	if view.phase == "defeat":
		defeat(view)

# Draw one party member's portrait information, resources, active effects, and planned skill.
static func hero(view: Control, index: int) -> void:
	var h: Dictionary = view.battle.party[index]
	var x := 382.0 + index * 258
	var selected: bool = view.battle.turn_cursor == index and view.battle.outcome.is_empty()

	if index > 0:
		line(view, Vector2(x - 14, 575), Vector2(x - 14, 739), Color("3b3b31"))

	var portrait: TextureRect = view.get_node("Portrait%d" % index)
	portrait.modulate = Color("777569") if h.hp <= 0 else Color.WHITE

	text(view, h.name, Vector2(x + 76, 605), 25, BRASS if selected else INK, true)
	text(view, h.instrument.capitalize(), Vector2(x + 77, 627), 14, MUTED)
	if selected:
		diamond(view, Vector2(x + 80, 650), 4, BRASS)
	text(view, "HP", Vector2(x + 5, 674), 12, MUTED)
	bar(view, Rect2(x + 32, 665, 119, 4), view.displayed_party_hp[index] / h.max_hp, HEALTH if h.hp > 0 else Color("94675d"))
	right(view, "%d/%d" % [h.hp, h.max_hp], Vector2(x + 151, 674), 67, 15)
	text(view, "MP", Vector2(x + 5, 699), 12, MUTED)
	bar(view, Rect2(x + 32, 690, 119, 3), float(h.mp) / h.max_mp, MAGIC)
	right(view, "%d/%d" % [h.mp, h.max_mp], Vector2(x + 151, 699), 67, 15, MAGIC)

# Show retry information and accuracy after a defeat.
static func defeat(view: Control) -> void:
	view.draw_rect(Rect2(0, 76, 1200, 456), Color(0.035, 0.035, 0.03, 0.68))
	view.draw_rect(Rect2(330, 170, 540, 318), Color("191a17"))

	line(view, Vector2(350, 187), Vector2(850, 187), BRASS)
	line(view, Vector2(350, 471), Vector2(850, 471), BRASS)
	text(view, "Defeat", Vector2(383, 268), 48, INK, true)

	var average := 0.0
	for score in view.resonance:
		average += score
	average /= maxf(1, view.resonance.size())

	text(view, "%d %s · %d%% accuracy" % [view.battle.round_number, "round" if view.battle.round_number == 1 else "rounds", roundi(average * 100)], Vector2(386, 311), 18, BRASS)
	view.draw_multiline_string(BODY, Vector2(386, 351), "The party falls. Regroup and try again.", HORIZONTAL_ALIGNMENT_LEFT, 423, 17, 2, MUTED)
