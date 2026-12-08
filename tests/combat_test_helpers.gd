extends RefCounted
const Rhythm = preload("res://combat/combat_rhythm.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")

## Historical regressions exercise the complete kits intended for later areas.
## Progression/tutorial integration tests deliberately do not use these fixtures.
static func use_full_kits(tree: SceneTree) -> void:
	var enemy = preload("res://combat/battle_enemy.gd")
	enemy.encounter = preload("res://tests/fixtures/warden_full.tres")
	enemy.witch = preload("res://tests/fixtures/witch_full.tres")
	tree.root.get_node("Tutorials").enabled = false

static func prepare(rhythm: Node) -> void:
	# Fast-forward only the visual intro when testing input/scoring directly.
	var battle = rhythm.get_parent()
	if battle.has_node("RhythmFocus") and not rhythm.gameplay_revealed:
		battle.focus.transition.custom_step(battle.focus.zoom_in_seconds + battle.focus.hud_fade_seconds + 0.1)

static func perfect(rhythm: Node) -> void:
	prepare(rhythm)
	rhythm.preparation_left = 0
	for note in rhythm.session.notes:
		if rhythm.instrument == "timpani":
			rhythm.session.click(note.time, Circles.COMBAT_AREA.position + note.position * Circles.COMBAT_AREA.size, Circles.COMBAT_AREA)
		else:
			var lane := 0
			while rhythm.instrument == "piano" and (1 << lane) != int(note.mask):
				lane += 1
			rhythm.session.press(note.time, lane, note.mask, note.direction)
	rhythm.time = rhythm.end_seconds
	rhythm.held = 15
	rhythm._process(0)

static func finish_round(scene: Node, accuracy: float = 1.0) -> bool:
	for tick in range(650):
		if scene.phase in ["select", "victory", "defeat"]:
			return true
		if scene.phase == "rhythm" and scene.rhythm.active:
			if accuracy == 1.0:
				perfect(scene.rhythm)
			else:
				scene.rhythm.resolve_now()
		await scene.get_tree().create_timer(0.02).timeout
	return false

static func settle(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
