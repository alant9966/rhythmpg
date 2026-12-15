extends Control
## Owns the editor-authored right-hand text panel; it never applies battle effects.
@onready var metadata: Label = $Layout/Metadata
@onready var title: Label = $Layout/Title
@onready var description: Label = $Layout/Description
@onready var summary: RichTextLabel = $Layout/Summary

func show_entry(entry: Dictionary) -> void:
	visible = not entry.is_empty()
	metadata.text = str(entry.get("meta", ""))
	metadata.visible = not metadata.text.is_empty()
	title.text = str(entry.get("title", ""))
	description.text = str(entry.get("description", ""))
	summary.text = str(entry.get("summary", ""))
