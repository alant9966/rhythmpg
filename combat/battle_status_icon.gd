extends Control
## The square frame, image, and counter are all authored in status_icon.tscn.
@onready var frame: Panel = $Frame
@onready var image: TextureRect = $Image
@onready var counter: Label = $Counter

func show_entry(entry: Dictionary) -> void:
	frame.self_modulate = entry.color
	image.texture = entry.texture
	counter.text = entry.amount
	tooltip_text = entry.tooltip
