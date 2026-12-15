extends Node
## Owns action timing and visuals. The scene applies rules only after windup reaches impact.
signal caption_changed(message: String)
const Actor = preload("res://combat/battle_actor.gd")
const GOLD := Color("c5ae7b")
const WHITE := Color("eee7d7")
const MUTED := Color("ada99e")
const TEAL := Color("9ca984")
const BLUE := Color("98a6b8")
@export var stage: Node2D
@export var roster: Node2D
@export var effects: Node2D
@export var feedback: Control
@export var audio: Node
@export var performance_notes: Node2D
var _generation := 0
var _tweens: Array[Tween] = []

func _ready() -> void:
	assert(stage != null and roster != null and effects != null and feedback != null and audio != null and performance_notes != null, "Assign ActionPresentation dependencies in the Inspector.")

# Hold the charge until the actor swings/casts, then wait for that same attack to arrive.
# Returning false lets restart/cancellation stop the scene before it applies any damage.
func windup_player(actor: int, action: Dictionary, accuracy: float) -> bool:
	var token := _generation
	var hero: Node2D = roster.party[actor]
	hero.play(Actor.Motion.GUARD if action.id == "guard" else hero.attack_motion)
	var charged: bool = performance_notes.has_charge(hero) and accuracy > 0
	var windup: float = performance_notes.release_effect.windup_seconds if charged else 0.18
	_move_to(hero, hero.ground + Vector2(-22 if hero.lunges_on_attack else -10, -4), windup, Tween.TRANS_QUAD)
	if accuracy > 0:
		effects.burst("charge", hero.position + Vector2(0, -80), .65, BLUE if actor == 1 else GOLD)
	if not await _wait(windup, token):
		return false
	if action.id == "joint" and accuracy > 0:
		performance_notes.finish()
		var origins: Array = []
		for ally in roster.party:
			ally.play(ally.attack_motion)
			origins.append(ally.position + Vector2(0, -80))
		effects.play_crescendo(roster.enemy.position + Vector2(0, -80), origins)
		if not await _wait(.55, token): return false
	elif charged and action.target == "enemy":
		performance_notes.release_attack(str(action.id), accuracy == 1.0)
		if not await _wait(performance_notes.release_effect.flight_seconds, token):
			return false
		performance_notes.release_effect.impact()
	elif charged:
		performance_notes.finish()
		if not await _wait(0.18, token):
			return false
	else:
		performance_notes.finish()
	return token == _generation

# Show an already-calculated skill result using movement, effects, sound, and floating text.
func play_player(actor: int, action: Dictionary, target: int, event: Dictionary, state: BattleState, wound_up: bool = false) -> void:
	var token := _generation
	var heroes: Array[Node2D] = roster.party
	var foe: Node2D = roster.enemy
	var accuracy: float = event.accuracy
	var enemy_action: bool = action.target == "enemy"
	var origin: Vector2 = heroes[actor].ground
	# Items and standalone presentation callers retain the short conventional windup.
	if not wound_up:
		heroes[actor].play(Actor.Motion.GUARD if action.id == "guard" else heroes[actor].attack_motion)
		_move_to(heroes[actor], origin + Vector2(-18, -5), 0.18, Tween.TRANS_QUAD)
		if not await _wait(0.18, token):
			return
	if event.missed:
		var point: Vector2 = foe.position if enemy_action else (heroes[target].position if target >= 0 else origin)
		feedback.show_popup("MISS", point + Vector2(0, -150), MUTED)
	elif enemy_action:
		if action.id == "joint":
			var origins: Array = []
			for hero in heroes:
				hero.play(hero.attack_motion)
				origins.append(hero.position + Vector2(0, -80))
			if not wound_up:
				effects.play_crescendo(foe.position + Vector2(0, -80), origins)
			stage.shake(12)
		if action.id != "joint":
			effects.play_effect("fire" if action.id == "flame" else heroes[actor].attack_effect, foe.position + Vector2(0, -95))
		feedback.show_popup(str(event.amount) if event.amount > 0 else "BARRIER", foe.position + Vector2(0, -150), GOLD if accuracy >= 0.8 else WHITE)
		if int(event.get("absorbed", 0)) > 0:
			feedback.show_popup("ABSORB %d" % event.absorbed, foe.position + Vector2(0, -185), BLUE)
		foe.flash = 0.22 if event.amount > 0 else 0.0
		foe.play(Actor.Motion.HURT if event.amount > 0 else Actor.Motion.GUARD)
		var flavor: String = "magic" if action.id == "joint" or actor == 1 else "thunder" if actor == 2 else "strike"
		var tint: Color = BLUE if actor == 1 else Color("88e9df") if actor == 2 else GOLD
		var heavy: bool = action.id in ["rend", "flame", "thunder", "joint"]
		if action.id == "flame":
			flavor = "fire"
			tint = Color("ffa86f")
		if event.amount == 0 and int(event.get("absorbed", 0)) > 0:
			flavor = "guard"
			tint = BLUE
		effects.burst(flavor, foe.position + Vector2(0, -90), 1.4 if event.perfect else 1.2 if heavy else 1.0, tint)
		audio.play_combat("finale" if action.id == "joint" else "magic" if flavor == "fire" else flavor, event.perfect or heavy)
		if event.perfect:
			effects.burst("magic", foe.position + Vector2(0, -90), 1.5, GOLD)
			audio.play_combat("critical")
		if event.amount > 0:
			_recoil(foe, -12 if event.perfect else -7)
		stage.shake(14 if action.id == "joint" else 9 if event.perfect else 6 if heavy or accuracy >= .8 else 3)
	elif action.id == "shield":
		audio.play_combat("guard", event.perfect)
		for i in range(state.party.size()):
			if state.party[i].hp > 0:
				effects.play_effect("shield", heroes[i].position + Vector2(0, -65))
				effects.burst("shield", heroes[i].position + Vector2(0, -65), 1, BLUE)
				feedback.show_popup("SHIELD +%d" % event.amount, heroes[i].position + Vector2(0, -140), BLUE)
	elif action.id in ["heal", "tonic", "ether"]:
		audio.play_combat("heal")
		effects.burst("heal", heroes[target].position + Vector2(0, -65), 1, TEAL)
		effects.play_effect("heal", heroes[target].position + Vector2(0, -65))
		feedback.show_popup("+%d MP" % event.mp if action.id == "ether" else "+%d HP" % event.amount, heroes[target].position + Vector2(0, -145), BLUE if action.id == "ether" else TEAL)
	elif action.id == "rally":
		audio.play_combat("heal", event.perfect)
		for i in range(state.party.size()):
			if state.party[i].hp > 0:
				effects.play_effect("heal", heroes[i].position + Vector2(0, -65))
				effects.burst("heal", heroes[i].position + Vector2(0, -65), 1, TEAL)
				feedback.show_popup("+%d MP" % event.amount, heroes[i].position + Vector2(0, -145), TEAL)
	else:
		audio.play_combat("guard")
		effects.burst("guard", origin + Vector2(0, -65), .8, BLUE)
		effects.play_effect("shield", origin + Vector2(0, -65))
		feedback.show_popup("GUARD %d%% / +%d MP" % [event.amount, event.mp], origin + Vector2(0, -155), BLUE)
	for change in event.get("rhythm_changes", []):
		feedback.show_status(state.party[change.actor].name, change.id, change.remaining, change.removed)
	if event.perfect:
		feedback.show_popup("PERFECT: " + str(event.bonus), (foe.position if enemy_action else origin) + Vector2(0, -205), GOLD)
	_move_to(heroes[actor], origin, 0.22)
	if not await _wait(0.22, token):
		return
	if not await _wait(0.36, token):
		return

# Show burning or a skipped turn first; otherwise animate the enemy and each ally it hits.
func play_enemy(event: Dictionary, announced: Dictionary, victory: bool) -> void:
	var token := _generation
	var heroes: Array[Node2D] = roster.party
	var foe: Node2D = roster.enemy
	if event.burn > 0:
		feedback.show_popup("BURN %d" % event.burn, foe.position + Vector2(0, -160), Color("ffa374"))
		effects.play_effect("fire", foe.position + Vector2(0, -90))
	if victory:
		await _wait(0.5, token)
		return
	if event.staggered:
		effects.burst("thunder", foe.position + Vector2(0, -100), .8, GOLD)
		audio.play_combat("guard")
		caption_changed.emit("ENEMY STAGGERED")
		feedback.show_popup("STAGGERED", foe.position + Vector2(0, -155), GOLD)
		await _wait(0.65, token)
		return
	# Defensive and charging moves have their own feedback rather than a fake attack lunge.
	if announced.kind == "heal":
		foe.play(Actor.Motion.CHANT)
		effects.play_effect("heal", foe.position + Vector2(0, -80))
		var recovery := "+%d HP" % event.get("healed", 0)
		if event.get("cleansed_burn", false):
			recovery += " / BURN CLEANSED"
		feedback.show_popup(recovery, foe.position + Vector2(0, -155), BLUE)
		caption_changed.emit(announced.name)
		await _wait(0.65, token)
		return
	if int(event.get("barrier", 0)) > 0 or bool(event.get("charging", false)):
		var charging := bool(event.get("charging", false))
		effects.burst("charge" if charging else "shield", foe.position + Vector2(0, -80), 1.5, Color("ee7888") if charging else BLUE)
		audio.play_combat("charge" if charging else "guard", charging)
		foe.play(Actor.Motion.CHANT if charging else Actor.Motion.GUARD)
		effects.play_effect("magic" if charging else "shield", foe.position + Vector2(0, -80))
		feedback.show_popup(("FINAL SENTENCE NEXT" if announced.id == "death_warrant" else "ROYAL PYRE NEXT" if announced.id == "raise_pyre" else "CATACLYSM NEXT") if charging else "BARRIER +%d" % event.barrier, foe.position + Vector2(0, -155), GOLD if charging else BLUE)
		caption_changed.emit(announced.description if charging else announced.name)
		await _wait(0.65, token)
		return
	var magical: bool = announced.move.magical
	foe.play(Actor.Motion.CAST if magical else Actor.Motion.ATTACK)
	if not magical:
		_move_to(foe, foe.ground + Vector2(75, 0), 0.2)
	if not await _wait(0.2, token):
		return
	audio.play_combat("finale" if announced.move.vfx == "execution" else "magic" if magical else "strike", announced.target == -1)
	stage.shake(12 if announced.move.vfx == "execution" else 5)
	if announced.move.vfx == "execution":
		var targets: Array = []
		for hero in heroes:
			targets.append(hero.position + Vector2(0, -80))
		effects.play_crescendo(foe.position + Vector2(0, -80), targets, true)
	var block_sound_played := false
	for hit in event.hits:
		var hero: Node2D = heroes[hit.target]
		if hit.amount > 0:
			effects.burst("magic" if magical else "strike", hero.position + Vector2(0, -80), 1.1, Color("ff9788"))
			_recoil(hero, 9)
		elif hit.absorbed > 0 or hit.amount == 0:
			effects.burst("guard", hero.position + Vector2(0, -80), 1.1, BLUE)
			if not block_sound_played:
				audio.play_combat("guard")
				block_sound_played = true
		hero.flash = 0.23 if hit.amount > 0 else 0.0
		hero.play(Actor.Motion.HURT if hit.amount > 0 else Actor.Motion.GUARD)
		effects.play_effect("magic" if magical or announced.target == -1 else "strike", hero.position + Vector2(0, -80))
		feedback.show_popup(str(hit.amount) if hit.amount > 0 else "BLOCK", hero.position + Vector2(0, -155), Color("ffc2ac"))
		if hit.absorbed > 0:
			feedback.show_popup("SHIELD -%d" % hit.absorbed, hero.position + Vector2(0, -195), BLUE)
		if int(hit.get("drained", 0)) > 0:
			feedback.show_popup("MP -%d" % hit.drained, hero.position + Vector2(0, -195), BLUE)
		if not str(hit.get("rhythm_status", "")).is_empty():
			feedback.show_status(hero.name, announced.move.rhythm_status, int(hit.get("rhythm_remaining", announced.move.status_performances)))
		if int(hit.get("broken", 0)) > 0:
			effects.burst("break", hero.position + Vector2(0, -80), 1.4, GOLD)
			feedback.show_popup("SHATTER -%d" % hit.broken, hero.position + Vector2(0, -195), MUTED)
		if int(hit.get("hexed", 0)) > 0:
			feedback.show_popup("THORN HEX", hero.position + Vector2(0, -195), GOLD)
		if int(hit.get("detonated", 0)) > 0:
			feedback.show_popup("HEX BURST", hero.position + Vector2(0, -195), GOLD)
	if int(event.get("healed", 0)) > 0:
		feedback.show_popup("+%d HP" % event.healed, foe.position + Vector2(0, -155), BLUE)
	_move_to(foe, foe.ground, 0.25)
	if not await _wait(0.25, token):
		return
	if not await _wait(0.4, token):
		return


func enemy_windup() -> void:
	effects.burst("charge", roster.enemy.position + Vector2(0, -85), .75, Color("eb8394"))
	audio.play_combat("charge")
	await _wait(0.4, _generation)

# Mark all earlier animations as outdated and stop their movement when restarting.
func cancel() -> void:
	_generation += 1
	performance_notes.clear()
	audio.stop_combat()
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()

# Keep track of movement animations so cancel() can stop every one of them.
func _move_to(actor: Node2D, destination: Vector2, duration: float, easing: Tween.TransitionType = Tween.TRANS_LINEAR) -> void:
	var tween := create_tween()
	_tweens.append(tween)
	tween.tween_property(actor, "position", destination, duration).set_trans(easing)

# Wait in game time, then report whether this still belongs to the current battle animation.
func _wait(duration: float, token: int) -> bool:
	# Timers finish even after a tween is killed; stale runs then exit cleanly.
	await get_tree().create_timer(duration, false).timeout
	return token == _generation

func _process(_delta: float) -> void:
	_tweens = _tweens.filter(func(tween: Tween): return tween.is_valid())

func _recoil(actor: Node2D, offset: float) -> void:
	var tween := create_tween()
	_tweens.append(tween)
	tween.tween_property(actor, "position", actor.ground + Vector2(offset, 0), .055)
	tween.tween_property(actor, "position", actor.ground, .18).set_trans(Tween.TRANS_QUAD)
