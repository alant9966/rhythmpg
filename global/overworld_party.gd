extends Node2D
## Visual followers replay Rowan's traversed route without affecting physics triggers.
const SHEET = preload("res://assets/characters/chars_1.png")
const GAP := 26.0
var leader: CharacterBody2D
var followers: Dictionary = {}
var trail: Array[Vector2] = []
func _ready():
    leader = get_parent().get_node("Warrior")
    # Join the map's existing Y-sort group so tree canopies can cover everyone.
    y_sort_enabled = true
    process_physics_priority = 10
    trail.append(leader.position)
    refresh()
func membership() -> Array[String]:
    var story = get_node("/root/Story")
    var flow = get_node("/root/EncounterFlow")
    var stage: int = flow.MAPS.find(get_parent().scene_file_path)
    var result: Array[String] = []
    if stage >= 1 or story.seen.has("warden") or story.active in ["warden","witch","king","executioner"] or flow.is_defeated(flow.MAPS[0],NodePath("static_enemy_1")):
        result.append("Lyra")
    if stage >= 2 or story.seen.has("witch") or story.active in ["witch","king","executioner"] or flow.is_defeated(flow.MAPS[1],NodePath("static_enemy_2")):
        result.append("Maro")
    return result
func frames_for(character: String) -> SpriteFrames:
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    var offset := Vector2(144,192) if character == "Lyra" else Vector2(0,192)
    var directions := ["down","left","right","up"]
    for row in range(4):
        frames.add_animation(directions[row])
        frames.set_animation_speed(directions[row],6)
        for column in [0,1,2,1]:
            var atlas := AtlasTexture.new()
            atlas.atlas = SHEET
            atlas.region = Rect2(offset + Vector2(column*48,row*48),Vector2(48,48))
            frames.add_frame(directions[row],atlas)
    return frames
func refresh():
    var changed := false
    var members := membership()
    for character in followers.keys():
        if character not in members:
            followers[character].queue_free()
            followers.erase(character)
            changed = true
    for character in members:
        if followers.has(character): continue
        var sprite := AnimatedSprite2D.new()
        sprite.name = character
        sprite.sprite_frames = frames_for(character)
        sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        add_child(sprite)
        followers[character] = sprite
        changed = true
    if changed: reseed()
func clear_segment(from: Vector2, to: Vector2) -> bool:
    var collider: CollisionShape2D = leader.get_node("CollisionShape2D")
    var query := PhysicsShapeQueryParameters2D.new()
    query.shape = collider.shape
    query.collision_mask = leader.collision_mask
    query.exclude = [leader.get_rid()]
    var steps := maxi(1,ceili(from.distance_to(to)/6))
    for step in range(1,steps+1):
        query.transform = Transform2D(0,from.lerp(to,float(step)/steps) + collider.position)
        if not get_world_2d().direct_space_state.intersect_shape(query,1).is_empty(): return false
    return true
func reseed():
    trail.clear()
    var previous := leader.position
    var occupied: Array[Vector2] = [previous]
    for character in membership():
        if not followers.has(character): continue
        var at := previous
        # A nearby, unobstructed formation also makes joining speakers visible.
        for offset in [Vector2(-24,12),Vector2(24,12),Vector2(0,26),Vector2(0,-26),Vector2(-24,-12),Vector2(24,-12)]:
            var candidate: Vector2 = previous + offset
            if occupied.all(func(point): return point.distance_to(candidate) >= 20) and clear_segment(previous,candidate):
                at = candidate
                break
        var sprite: AnimatedSprite2D = followers[character]
        sprite.position = at
        face(sprite,leader.position-at,false)
        occupied.append(at)
        previous = at
    for index in range(occupied.size()-1,-1,-1): trail.append(occupied[index])
func point_behind(distance: float) -> Vector2:
    for index in range(trail.size()-1,0,-1):
        var length := trail[index].distance_to(trail[index-1])
        if length >= distance: return trail[index].lerp(trail[index-1],distance/maxf(length,.001))
        distance -= length
    return trail[0]
func face(sprite: AnimatedSprite2D, direction: Vector2, moving: bool):
    if direction.length_squared() > .01:
        var animation := "right" if direction.x > 0 else "left"
        if absf(direction.y) > absf(direction.x): animation = "down" if direction.y > 0 else "up"
        sprite.animation = animation
    if moving: sprite.play()
    else:
        sprite.stop()
        sprite.frame = 1
func _physics_process(_delta: float):
    if not is_instance_valid(leader): return
    if trail.back().distance_to(leader.position) > 96:
        reseed()
        return
    if trail.back().distance_to(leader.position) < .1:
        for sprite in followers.values(): face(sprite,Vector2.ZERO,false)
        return
    trail.append(leader.position)
    while trail.size() > 200: trail.pop_front()
    var index := 0
    for character in membership():
        if not followers.has(character): continue
        index += 1
        var sprite: AnimatedSprite2D = followers[character]
        var next := point_behind(GAP*index)
        var motion := next-sprite.position
        sprite.position = next
        face(sprite,motion,motion.length_squared() > .01)
