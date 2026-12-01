extends RefCounted
## Both rhythm hosts use the same click/key rules and mouse-coordinate conversion.

static func is_hit(event: InputEvent, shell: Node) -> bool:
	if event is InputEventMouseButton:
		return event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if event is InputEventKey:
		return event.pressed and not event.echo and (shell.matches(event, "circle_1") or shell.matches(event, "circle_2"))
	return false

# Keys hit where the mouse is aimed, exactly like a left-click. They never auto-aim.
static func local_pointer(canvas: CanvasItem, event: InputEvent) -> Vector2:
	if event is InputEventMouseButton:
		return canvas.get_global_transform_with_canvas().affine_inverse() * event.position
	return canvas.get_local_mouse_position()
