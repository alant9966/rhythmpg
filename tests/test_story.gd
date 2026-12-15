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
func wait_scene(path: String):
    for i in range(100):
        await process_frame
        if current_scene != null and current_scene.scene_file_path == path:
            await Helpers.settle(self)
            return true
    return false
func finish(story):
    for i in range(10):
        if story.active.is_empty(): return
        story.advance()
        await process_frame
func run():
    root.get_node("Tutorials").enabled = false
    var story = root.get_node("Story")
    var flow = root.get_node("EncounterFlow")
    var map = load(flow.DEFAULT_MAP).instantiate()
    root.add_child(map)
    current_scene = map
    await Helpers.settle(self)
    check(story.active == "opening" and paused, "The opening pauses exploration")
    var camera = map.get_node("Warrior/Camera2D")
    var half: Vector2 = root.get_visible_rect().size / camera.zoom * .5
    var view := Rect2(camera.get_screen_center_position()-half,half*2)
    check(Rect2(camera.limit_left,camera.limit_top,camera.limit_right-camera.limit_left,camera.limit_bottom-camera.limit_top).grow(.1).encloses(view), "Dialogue view stays inside the painted map bounds")
    var saved_zoom: Vector2 = story._camera_zoom
    var before: Vector2 = map.get_node("Warrior").position
    await create_timer(.12).timeout
    check(story.body.visible_characters > 0 and story.body.visible_characters < story.body.get_total_character_count(), "Text types progressively")
    story.advance()
    check(story.line_index == 0 and story.body.visible_characters == story.body.get_total_character_count(), "First click reveals without skipping a line")
    story.advance()
    check(story.line_index == 1 and story.body.text == "...", "Second click advances the exact supplied text")
    check(map.get_node("Warrior").position == before, "Dialogue freezes movement")
    var music = root.get_node("WorldMusic").player
    check(music.playing and not music.stream_paused and is_equal_approx(music.volume_db,-22), "Map music continues quietly")
    await finish(story)
    check(not paused and story.seen.has("opening") and is_equal_approx(music.volume_db,-12), "Opening completion restores exploration")
    check(map.get_node("Warrior/Camera2D").offset == story._camera_offset, "Dialogue restores the normal exploration camera")
    check(camera.zoom == saved_zoom, "Dialogue restores the original map zoom")
    flow.restore_map(map)
    check(story.active.is_empty(), "Reloading/restoring the map does not repeat the opening")
    var ids := ["warden","witch","king","executioner"]
    for i in range(4):
        var path: String = flow.MAPS[i]
        if current_scene.scene_file_path != path:
            change_scene_to_file(path)
            await wait_scene(path)
        map = current_scene
        check(flow.begin(map.get_node("Warrior"),map.get_node("static_enemy_%d" % (i+1))), "Begin the real encounter")
        await wait_scene("res://scenes/combat.tscn")
        var battle = current_scene
        if i == 0:
            var saved: Dictionary = battle.make_save()
            check(saved.story_seen.has("opening") and battle.valid_save(saved), "Narrative flags are retained in valid battle saves")
            saved.story_seen = {"unknown": true}
            check(not battle.valid_save(saved), "Save validation rejects unknown narrative flags")
        battle.victory_return_delay = .05
        battle.battle.enemy.hp = 0
        battle.battle._check_outcome()
        battle._show_outcome()
        await create_timer(.15).timeout
        await wait_scene(path)
        check(story.active == ids[i] and paused, "Victory opens the correct dialogue: " + ids[i])
        var dialogue_camera = current_scene.get_node("Warrior/Camera2D")
        var dialogue_half: Vector2 = root.get_visible_rect().size / dialogue_camera.zoom * .5
        var dialogue_view := Rect2(dialogue_camera.get_screen_center_position()-dialogue_half,dialogue_half*2)
        check(Rect2(dialogue_camera.limit_left,dialogue_camera.limit_top,dialogue_camera.limit_right-dialogue_camera.limit_left,dialogue_camera.limit_bottom-dialogue_camera.limit_top).grow(.1).encloses(dialogue_view), "Victory dialogue cannot expose empty map edges")
        check(not current_scene.has_node("static_enemy_%d" % (i+1)), "Boss is removed before dialogue")
        var party = current_scene.get_node("PartyFollowers")
        check(party.followers.size() == (1 if i == 0 else 2), "Joining speakers are visible in the world during dialogue")
        await create_timer(.05).timeout
        check(story.body.get_content_height() <= story.body.size.y, "Dialogue text fits the box")
        await finish(story)
        check(story.seen.has(ids[i]), "Completed victory dialogue is remembered")
    check(story.ended and story.ending.visible and paused and story.active.is_empty(), "Final dialogue ends the demo with a frozen end screen")
    story.ended = false
    story.ending.hide()
    story.cancel()
    current_scene.queue_free()
    await create_timer(.2).timeout
    print("Story: %d checks, %d failures" % [checks, failures])
    quit(0 if failures == 0 else 1)
