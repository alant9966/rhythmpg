extends HBoxContainer
## Reuse the preplaced slots instead of creating UI nodes during combat.
var _shown: Array[Dictionary] = []

func refresh(entries: Array[Dictionary]) -> void:
	if entries == _shown:
		return
	_shown = entries.duplicate(true)
	assert(entries.size() <= get_child_count(), "Add more status slots in the editor for this row.")
	for index in range(get_child_count()):
		var slot: Control = get_child(index)
		slot.visible = index < entries.size()
		if slot.visible:
			slot.show_entry(entries[index])
