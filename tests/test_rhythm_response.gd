extends SceneTree
## Verify note-driven visuals without changing combat damage or requiring real-time key presses.
const Maps = preload("res://combat/combat_beatmaps.gd")
const Charts = preload("res://rhythm/practice_charts.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Session = preload("res://rhythm/rhythm_session.gd")
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0

class SongClock extends Node:
	var song: Resource = preload("res://combat/beatmaps/warden_song.tres")
	var position := 0.0
	func song_time() -> float:
		return position

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

# Future circles and a late, unhit current circle must still have separate target discs.
func separated(notes: Array[Dictionary], area: Rect2) -> bool:
	for index in range(notes.size()):
		var point: Vector2 = area.position + notes[index].position * area.size
		if not area.grow(-Circles.RADIUS).has_point(point):
			return false
		for next in range(index + 1, notes.size()):
			if notes[next].time - notes[index].time > Circles.APPROACH + Session.GOOD_WINDOW:
				break
			if ((notes[next].position - notes[index].position) * area.size).length() < 2 * Circles.RADIUS + 6:
				return false
	return true

func hit(rhythm: Node, note: Dictionary) -> void:
	if rhythm.instrument == "timpani":
		rhythm.session.click(note.time, Circles.COMBAT_AREA.position + note.position * Circles.COMBAT_AREA.size, Circles.COMBAT_AREA)
	else:
		var lane := 0
		while rhythm.instrument == "piano" and (1 << lane) != int(note.mask):
			lane += 1
		rhythm.session.press(note.time, lane, note.mask, note.direction)

func run() -> void:
	root.get_node("Story").enabled = false
	Helpers.use_full_kits(self)
	for tier in ["simple", "standard", "advanced"]:
		for variation in range(6):
			check(separated(Maps.chart("timpani", 3, variation, tier), Circles.COMBAT_AREA), "%s circle map %d has no simultaneous target overlap" % [tier, variation])
	for variation in range(6):
		check(separated(Charts.make_chart("timpani", variation), Circles.PRACTICE_AREA), "Practice map %d keeps targets separate across bar joins" % variation)
	var scene = load("res://scenes/combat.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await Helpers.settle(self)
	var rhythm = scene.rhythm
	var clock := SongClock.new()
	root.add_child(clock)
	rhythm.song_clock = clock
	var particles = scene.performance_notes
	var feedback = rhythm.hit_feedback
	rhythm.set_process(false)
	particles.set_process(false)
	feedback.set_process(false)
	for actor in range(3):
		var mode: String = scene.battle.party[actor].instrument
		rhythm.start(mode, "Feedback test", 3, "", "advanced")
		particles.begin(scene.heroes[actor], mode)
		rhythm.gameplay_revealed = false
		rhythm._process(0.8)
		check(rhythm.preparation_left == rhythm.EMPTY_RUNWAY_SECONDS and not feedback.visible, mode + " countdown waits for HUD fade/reveal")
		rhythm.reveal_gameplay()
		var sequence: Array[String] = []
		for tick in range(4):
			clock.position += 0 if tick == 0 else 0.5
			rhythm._process(0 if tick == 0 else 0.5)
			sequence.append(feedback.countdown_text())
		check(sequence == ["3", "2", "1", "Start!"], mode + " displays the complete countdown")
		check(not rhythm.audio.player.playing and rhythm.session.stray_inputs == 0, mode + " countdown precedes chart playback and scoring")
		clock.position += 0.5
		rhythm._process(0.5)
		check(scene.audio.music.playing and not rhythm.audio.player.playing and feedback.countdown_text() == "", mode + " joins the ongoing song after countdown")
		rhythm.audio.stop()
		var first: Dictionary = rhythm.session.notes[0]
		hit(rhythm, first)
		check(particles.hit_count == 1 and particles.pool[0].visible and feedback.bursts.size() == 1, mode + " successful note immediately creates both visual effects")
		check(feedback.message == "Perfect" and feedback._swell(0.08) > 1.1 and is_equal_approx(feedback._swell(0.25), 1.0), mode + " judgement briefly swells and settles")
		var hp: int = scene.battle.enemy.hp
		rhythm.session.advance(first.time, 15)
		check(particles.hit_count == 1 and scene.battle.enemy.hp == hp, mode + " effects cannot duplicate hits or apply damage")
		particles._process(0.2)
		var position: Vector2 = particles.pool[0].position
		var shell = root.get_node("GameShell")
		shell.open_menu()
		await create_timer(0.1).timeout
		check(particles.pool[0].position == position, mode + " particles stay frozen while globally paused")
		shell.resume_game(false)
		particles._process(0.2)
		check(particles.pool[0].position != position, mode + " particles gently float during performance")
		particles.hold_charge()
		particles._process(0.25)
		check(particles.phase == "charge" and particles.release_effect.visible, mode + " notes form a held charge")
		particles.release_attack("attack", true)
		particles.release_effect.animation.seek(0.5, true)
		particles.release_effect._process(0)
		check(particles.release_effect.position.x < position.x, mode + " unified attack moves toward the enemy")
		particles.release_effect.impact()
		particles.release_effect._process(0.3)
		particles._process(0.2)
		check(particles.phase == "idle" and particles.pool.all(func(sprite): return not sprite.visible), mode + " charged impact clears")
		particles.begin(scene.heroes[actor], mode)
		particles.add_note(first)
		particles._process(0.2)
		particles.finish()
		particles._process(0.2)
		check(particles.pool[0].modulate.a < 1, mode + " support energy fades instead of attacking")
		particles._process(0.5)
		check(particles.phase == "idle", mode + " support particles clear at the end")
		# A miss reports a judgement but must never mint musical energy.
		particles.begin(scene.heroes[actor], mode)
		rhythm.session.advance(rhythm.end_seconds, 0)
		check(particles.hit_count == 0, mode + " misses create no music notes")
		feedback._process(1.0)
		check(feedback.bursts.is_empty() and feedback.message_age > feedback.judgement_lifetime, mode + " hit feedback expires")
		rhythm.cancel()
	# Sustains and chords count their initial note heads, rather than every scoring event.
	rhythm.start("piano", "Chord test")
	particles.begin(scene.heroes[1], "piano")
	var holds: Array[Dictionary] = [{"time": 1.0, "mask": 1, "duration": 0.4, "direction": 0}, {"time": 1.0, "mask": 4, "duration": 0.4, "direction": 0}]
	rhythm.session.setup("piano", holds)
	for note in holds:
		hit(rhythm, note)
	rhythm.session.advance(1.4, 5)
	check(particles.hit_count == 2 and rhythm.session.accuracy() == 1.0, "A two-key held chord creates exactly two sprites, not four")
	check(particles.pool.size() == 32 and particles.get_node("Particles").get_child_count() == 32, "Particle nodes are authored once and reused")
	particles.hold_charge()
	particles.release_attack("attack", true)
	scene.restart()
	check(particles.phase == "idle" and particles.pool.all(func(sprite): return not sprite.visible), "Restart cancels an in-flight volley")
	scene.audio.music.stop()
	scene.queue_free()
	clock.queue_free()
	await create_timer(0.2).timeout
	print("Rhythm response: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
