extends VBoxContainer
## One short illustrated lesson at a time, accessible from pause or the lab.
signal topic_changed(index: int)
const Diagram = preload("res://ui/rhythm_diagram.gd")
const Style = preload("res://rhythm/rhythm_theme.gd")
const TOPICS := ["Battle basics", "Rowan / Guitar", "Lyra / Piano", "Maro / Drums", "Late-game tips"]
var shell: Node
var selected := 0
var body: VBoxContainer
var tabs: Array[Button] = []
func setup(owner_shell: Node, topic: int = 0):
	shell = owner_shell
	selected = clampi(topic, 0, TOPICS.size() - 1)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for i in range(TOPICS.size()):
		var button := Button.new()
		button.text = TOPICS[i]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 40
		Style.button(button)
		button.add_theme_stylebox_override("focus", Style.panel(Color(0, 0, 0, 0), Style.GOLD))
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(show_topic.bind(i))
		row.add_child(button)
		tabs.append(button)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	add_child(body)
	show_topic(selected)
func label(value: String, px: int, tint: Color = Style.INK, parent: Node = null) -> Label:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", px)
	item.add_theme_color_override("font_color", tint)
	(parent if parent else body).add_child(item)
	return item
func show_topic(index: int):
	selected = index
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	for i in range(tabs.size()):
		tabs[i].add_theme_stylebox_override("normal", Style.panel(Color("3b3d30") if i == index else Color("23251f"), Style.GOLD if i == index else Color("5c5646")))
		tabs[i].add_theme_color_override("font_color", Style.GOLD if i == index else Style.INK)
	var diagram := Diagram.new()
	diagram.mode = ["battle", "guitar", "piano", "timpani", "effects"][index]
	diagram.shell = shell
	body.add_child(diagram)
	var steps: Array = [
		["Choose a skill for each standing ally. Use Items if you need HP or MP.", "Allies and enemies act by DEX (speed). Play each ally's rhythm before their skill.", "Better timing makes skills stronger. Aim for 100% to earn a Perfect bonus."],
		["Hold the highlighted fret keys before the notes arrive.", "Keep holding. Press the matching up or down strum key at the white line.", "Watch the arrows: several ups or downs can appear in a row."],
		["Each falling note belongs to the key beneath its lane.", "Press that key when the note touches the white line.", "Press chords together. For a long note, hold until its tail ends."],
		["Move the mouse inside the next numbered circle. Gold shows which is next.", "Wait for the outer ring to shrink to the circle's edge, then hit.", "Use a mouse click or either hit key. Keep your pointer inside the target."],
		["Music effects change how notes look or sound. They stay synced to the song.", "Read the effects list beside the rhythm. Counters count performances, not seconds.", "In the final fight, spend 30 MP across the team to ready Joint Finale. Rowan uses it when all three allies are standing."]
	][index]
	for i in range(steps.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var number := label("%02d" % (i + 1), 16, Style.GOLD, row)
		number.custom_minimum_size.x = 22
		var instruction := label(steps[i], 17, Style.INK, row)
		instruction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tips := [
		"Rowan starts alone. Lyra joins in fight 2; Maro joins in fight 3. All skills unlock for the final boss.",
		"Practice changes fret shapes between bars. In battle, keep the displayed shape for the phrase.",
		"Missing a note is okay. Keep playing the next notes to improve your score.",
		"Early hits and clicks outside targets lower accuracy. Move first, then wait for the ring.",
		"HP potions clear negative music effects. Later healing and Guard can grant Clarity. Joint Finale plays guitar, piano, then drums."
	]
	label(tips[index], 14, Style.GOLD)
	label("Esc: back to pause menu   /   Rhythm Lab: practice without spending HP or MP", 13, Style.MUTED)
	topic_changed.emit(index)
