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
    var story = root.get_node("Story")
    var flow = root.get_node("EncounterFlow")
    for stage in range(4):
        change_scene_to_file(flow.MAPS[stage])
        await Helpers.settle(self)
        await physics_frame
        var map = current_scene
        var party = map.get_node("PartyFollowers")
        check(party.followers.size() == mini(stage,2), "Each map has the correct joined members")
        check(map.y_sort_enabled and party.y_sort_enabled and map.get_node("Warrior").z_index == 0, "Party shares the map tree Y-sort layer without lifting Rowan above scenery")
        for sprite in party.followers.values():
            check(sprite is AnimatedSprite2D and not sprite is PhysicsBody2D, "Followers cannot block movement or start encounters")
            check(sprite.z_index == 0 and sprite.z_as_relative, "Follower depth remains in the scenery Y-sort group")
            check(sprite.position.distance_to(map.get_node("Warrior").position) < 80, "Followers spawn near Rowan")
            check(sprite.sprite_frames.has_animation("right") and sprite.sprite_frames.get_frame_count("up") == 4, "Followers have directional walking frames")
    var map = current_scene
    var party = map.get_node("PartyFollowers")
    party.set_physics_process(false)
    var leader = map.get_node("Warrior")
    leader.set_physics_process(false)
    # A synthetic traversed L path checks route replay rather than diagonal chasing.
    leader.position = Vector2(500,500)
    party.trail.assign([Vector2(420,500),Vector2(500,500)])
    for y in range(502,563,2):
        leader.position = Vector2(500,y)
        party._physics_process(.016)
        for sprite in party.followers.values():
            check(is_equal_approx(sprite.position.x,500) or is_equal_approx(sprite.position.y,500), "Followers stay on Rowan's traversed corner")
    check(party.followers.Lyra.position.distance_to(leader.position) <= 27, "Lyra follows closely")
    check(party.followers.Maro.position.distance_to(party.followers.Lyra.position) <= 27, "Maro follows behind Lyra")
    party._physics_process(.016)
    check(party.followers.values().all(func(sprite): return not sprite.is_playing()), "Followers stop walking when Rowan stops")
    leader.position += Vector2(200,0)
    party._physics_process(.016)
    check(party.followers.Lyra.position.distance_to(leader.position) < 80, "Teleports reset the trail instead of dragging followers through the map")
    map.queue_free()
    await Helpers.settle(self)
    # Recruitment on map one is visible immediately, before its dialogue completes.
    change_scene_to_file(flow.DEFAULT_MAP)
    await Helpers.settle(self)
    map = current_scene
    party = map.get_node("PartyFollowers")
    story.enabled = true
    story.start(map,"warden")
    check(paused and party.followers.has("Lyra"), "Lyra appears while her joining line is running")
    var point: Vector2 = party.followers.Lyra.position
    await create_timer(.1).timeout
    check(party.followers.Lyra.position == point, "Dialogue freezes the following formation")
    story.cancel()
    story.enabled = false
    map.queue_free()
    await create_timer(.2).timeout
    print("Overworld party: %d checks, %d failures" % [checks, failures])
    quit(0 if failures == 0 else 1)
