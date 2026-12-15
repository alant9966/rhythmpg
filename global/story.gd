extends CanvasLayer
## Session narrative. Modal UI has an independent typing clock; maps stay frozen.
const LINES := {
 "opening": ["Rowan", ["I'm almost there. Once I get to the city, I can finally...", "...", "No. No use dwelling on the past. Let's push forward."]],
 "warden": ["Lyra", ["Hey there! Those were some impressive combat skills.", "I was just passing by, but it looks like we're going in the same direction. Let's travel together! The name's Lyra.", "What? The lyre? Where did you get that idea? I'm a pianist..."]],
 "witch": ["Maro", ["You two! Stop! In the name of Highvyrn's royal guard, please wait!", "Thank the Apostles I caught up with you. On the road to the city, I presume?", "The monsters up ahead have been especially aggressive lately. Please, allow me to escort you."]],
 "king": ["Maro", ["Alright, let's keep moving!"]],
 "executioner": ["Rowan", ["That should be the last one before we reach the city. But why does it feel...", "...! Lyra, watch out-!"]]
}
const PORTRAITS := {"Rowan": preload("res://assets/characters/warrior.png"), "Lyra": preload("res://assets/characters/mage.png"), "Maro": preload("res://assets/characters/fighter.png")}
const Style = preload("res://rhythm/rhythm_theme.gd")
var enabled := true
var seen: Dictionary = {}
var pending := ""
var active := ""
var line_index := 0
var typed := 0.0
var ended := false
var owner_ref: WeakRef
var screen: Control
var speaker: Label
var body: RichTextLabel
var counter: Label
var portrait: TextureRect
var ending: Control
var _queued := false
var _camera_ref: WeakRef
var _camera_offset := Vector2.ZERO
var _camera_zoom := Vector2.ONE
func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 160
    screen = Control.new()
    screen.size = Vector2(1200,800)
    add_child(screen)
    var dim := ColorRect.new()
    dim.color = Color(0,0,0,.15)
    dim.size = screen.size
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    screen.add_child(dim)
    var panel := Panel.new()
    panel.position = Vector2(30,568)
    panel.size = Vector2(1140,202)
    panel.add_theme_stylebox_override("panel", Style.panel(Color("191a17"),Style.GOLD))
    screen.add_child(panel)
    portrait = TextureRect.new()
    portrait.position = Vector2(65,422)
    portrait.size = Vector2(225,300)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    screen.add_child(portrait)
    speaker = label(screen,Vector2(310,586),Vector2(700,36),26,Style.GOLD)
    speaker.add_theme_font_override("font",preload("res://ui/display_font.tres"))
    body = RichTextLabel.new()
    body.position = Vector2(310,634)
    body.size = Vector2(810,86)
    body.scroll_active = false
    body.add_theme_font_override("normal_font",preload("res://ui/clear_font.tres"))
    body.add_theme_font_size_override("normal_font_size",22)
    body.add_theme_color_override("default_color",Style.INK)
    screen.add_child(body)
    counter = label(screen,Vector2(1060,590),Vector2(75,30),16,Style.MUTED)
    label(screen,Vector2(310,736),Vector2(810,24),14,Style.MUTED).text = "Click to reveal / continue    |    Enter / Space"
    ending = Control.new()
    ending.size = Vector2(1200,800)
    screen.add_child(ending)
    var black := ColorRect.new()
    black.size = ending.size
    black.color = Color("10110f")
    ending.add_child(black)
    var title := label(ending,Vector2(100,270),Vector2(1000,64),38,Style.GOLD)
    title.text = "Thank you for playing the demo for RhythmPG!"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_override("font",preload("res://ui/display_font.tres"))
    var farewell := label(ending,Vector2(160,362),Vector2(880,100),24,Style.INK)
    farewell.text = "The story of Rowan, Lyra, and Maro is not over yet..."
    farewell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var quit := Button.new()
    quit.text = "Exit demo"
    quit.position = Vector2(480,510)
    quit.size = Vector2(240,48)
    Style.button(quit)
    quit.pressed.connect(func(): get_tree().quit())
    ending.add_child(quit)
    ending.hide()
    screen.hide()
    get_viewport().size_changed.connect(_fit)
    _fit()
func label(parent: Node, at: Vector2, bounds: Vector2, px: int, tint: Color) -> Label:
    var item := Label.new()
    item.position = at
    item.size = bounds
    item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    item.add_theme_font_override("font",preload("res://ui/clear_font.tres"))
    item.add_theme_font_size_override("font_size",px)
    item.add_theme_color_override("font_color",tint)
    parent.add_child(item)
    return item
func _fit():
    var available := get_viewport().get_visible_rect().size
    var zoom := minf(available.x/1200,available.y/800)
    scale = Vector2.ONE * zoom
    offset = (available-Vector2(1200,800)*zoom)*.5
    screen.get_child(0).position = -offset / zoom
    screen.get_child(0).size = available / zoom
    ending.get_child(0).position = -offset / zoom
    ending.get_child(0).size = available / zoom
    if _camera_ref != null and is_instance_valid(_camera_ref.get_ref()):
        _frame_camera(_camera_ref.get_ref())
func map_ready(map: Node):
    if not enabled: pending = ""; return
    var key := pending
    pending = ""
    if key.is_empty() and map.scene_file_path == preload("res://global/encounter_flow.gd").DEFAULT_MAP and not seen.has("opening"):
        key = "opening"
    if key.is_empty() or seen.has(key): return
    if key != "opening": seen.opening = true
    start(map,key)
func start(owner: Node, key: String):
    if not active.is_empty() or ended or key not in LINES: return
    owner_ref = weakref(owner)
    active = key
    line_index = 0
    var party = owner.get_node_or_null("PartyFollowers")
    if party != null: party.refresh()
    for action in ["up","down","left","right"]: Input.action_release(action)
    var player = owner.get_node_or_null("Warrior")
    if player != null: player.velocity = Vector2.ZERO
    var camera = owner.get_node_or_null("Warrior/Camera2D")
    if camera != null:
        _camera_ref = weakref(camera)
        _camera_offset = camera.offset
        _camera_zoom = camera.zoom
        _frame_camera(camera)
    var shell = get_node("/root/GameShell")
    shell.open_menu(true)
    shell.layer.hide()
    screen.show()
    _render()
func _frame_camera(camera: Camera2D):
    # Offset bypasses Camera2D limits. Resize the view first, then constrain its
    # full world rectangle so dialogue cannot reveal space outside the map.
    var available := get_viewport().get_visible_rect().size
    var bounds := Rect2(camera.limit_left,camera.limit_top,camera.limit_right-camera.limit_left,camera.limit_bottom-camera.limit_top)
    var factor := maxf(1.0,maxf(available.x / maxf(bounds.size.x * _camera_zoom.x,1),available.y / maxf(bounds.size.y * _camera_zoom.y,1))) * 1.08
    camera.zoom = _camera_zoom * factor
    camera.offset = _camera_offset
    camera.force_update_scroll()
    var center := camera.get_screen_center_position()
    var half := available / camera.zoom * .5
    var wanted := center + Vector2(0,available.y / camera.zoom.y * .12)
    var constrained := Vector2(clampf(wanted.x,bounds.position.x+half.x,bounds.end.x-half.x),clampf(wanted.y,bounds.position.y+half.y,bounds.end.y-half.y))
    camera.offset += constrained-center
    camera.force_update_scroll()
func _render():
    typed = 0
    speaker.text = LINES[active][0]
    body.text = LINES[active][1][line_index]
    body.visible_characters = 0
    counter.text = "%d / %d" % [line_index+1,LINES[active][1].size()]
    var atlas := AtlasTexture.new()
    atlas.atlas = PORTRAITS[speaker.text]
    atlas.region = Rect2(6,48,36,46)
    portrait.texture = atlas
func _process(delta: float):
    if active.is_empty(): return
    if owner_ref.get_ref() == null or owner_ref.get_ref() != get_tree().current_scene:
        cancel()
        return
    typed += delta * 35
    body.visible_characters = mini(body.get_total_character_count(),int(typed))
func advance():
    _queued = false
    if active.is_empty() or ended: return
    if body.visible_characters < body.get_total_character_count():
        typed = body.get_total_character_count()
        body.visible_characters = int(typed)
        return
    line_index += 1
    if line_index < LINES[active][1].size(): _render(); return
    seen[active] = true
    if active == "executioner":
        active = ""
        ended = true
        ending.show()
        ending.get_child(3).grab_focus()
    else: cancel()
func cancel():
    if _camera_ref != null:
        var camera = _camera_ref.get_ref()
        if is_instance_valid(camera):
            camera.offset = _camera_offset
            camera.zoom = _camera_zoom
            camera.force_update_scroll()
        _camera_ref = null
    active = ""
    owner_ref = null
    screen.hide()
    get_node("/root/GameShell").resume_game(false)
func _input(event: InputEvent):
    if ended:
        if event is InputEventKey and event.physical_keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_TAB]: get_viewport().set_input_as_handled()
        return
    if active.is_empty(): return
    get_viewport().set_input_as_handled()
    var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
    var confirm: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
    if (click or confirm) and not _queued:
        _queued = true
        advance.call_deferred()
