extends SceneTree
const Helpers = preload("res://tests/combat_test_helpers.gd")
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, message: String):
    checks += 1
    if not ok:
        failures += 1
        push_error(message)
func run():
    root.get_node("Story").enabled = false
    root.get_node("Tutorials").enabled = false
    var scene = load("res://scenes/combat.tscn").instantiate()
    scene.encounter_id = "executioner"
    root.add_child(scene)
    current_scene = scene
    await Helpers.settle(self)
    scene.battle.joint_charge = 30
    scene._show_commands()
    await Helpers.settle(self)
    scene.menu._highlight(3)
    check(scene.hud.details.visible and not scene.hud.shows_party_cards(), "Finale preview replaces cards")
    check(not scene.hud.get_node("Portrait0").visible and not scene.hud.active_highlight.visible, "No portrait or selection frame overlaps details")
    scene.menu._highlight(0)
    check(not scene.hud.details.visible and scene.hud.shows_party_cards(), "Leaving finale restores cards")
    var before: float = scene.audio.song_time()
    scene.audio.music.stop()
    await create_timer(.5).timeout
    check(scene.audio.music.playing and scene.audio.song_time() >= before, "Unexpected silence recovers without reversing beatmap time")
    var shell = root.get_node("GameShell")
    shell.open_menu()
    before = scene.audio.song_time()
    await create_timer(.4).timeout
    check(scene.audio.music.stream_paused and scene.audio.song_time() == before, "Recovery respects intentional pause")
    shell.resume_game(false)
    scene.effects.play_crescendo(Vector2(300,350), [Vector2(700,400),Vector2(900,300),Vector2(1000,500)])
    check(scene.effects.get_child_count() == 1, "Joint chord uses one self-contained animated layer")
    await create_timer(1.4).timeout
    check(scene.effects.get_child_count() == 0, "Joint notes and resonance clean up")
    scene.queue_free()
    await create_timer(.2).timeout
    print("Final polish: %d checks, %d failures" % [checks, failures])
    quit(0 if failures == 0 else 1)
