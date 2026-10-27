extends RefCounted
## Node lookup and simulated mouse input, shared by the debug bridge and the UI tests.
## Positions are game pixels (the 640x360 viewport).


## Empty path: the current scene. "/root/..." is absolute; otherwise relative to the current
## scene, then any node with that name.
static func find_node(tree: SceneTree, path: String) -> Node:
	var scene := tree.current_scene
	if path.is_empty():
		return scene
	if path.begins_with("/"):
		return tree.root.get_node_or_null(path)
	var n: Node = scene.get_node_or_null(path) if scene else null
	if n == null:
		n = tree.root.find_child(path, true, false)
	return n


## A node name/path (its centre) or [x, y] -> Vector2, or an error String.
static func point(tree: SceneTree, target: Variant) -> Variant:
	if typeof(target) == TYPE_NIL:
		return "Pass a node name or x and y."
	if target is Array and target.size() == 2:
		return Vector2(float(target[0]), float(target[1]))
	var n := find_node(tree, str(target))
	if n == null:
		return "No node '%s'." % target
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return "Node '%s' is hidden." % target
	if n is Control:
		return (n as Control).get_global_rect().get_center()
	if n is Node2D:
		return (n as Node2D).get_global_transform_with_canvas().origin
	return "Node '%s' has no position on screen." % target


## Moves to the target, presses and releases. Returns {"ok", "x", "y"} or {"ok": false, "error"}.
static func click(tree: SceneTree, target: Variant, button: MouseButton = MOUSE_BUTTON_LEFT) -> Dictionary:
	var p: Variant = point(tree, target)
	if p is String:
		return Sim.fail(p)
	mouse_move(tree, p, 0)
	await tree.process_frame
	mouse_button(tree, p, button, true)
	await tree.process_frame
	mouse_button(tree, p, button, false)
	await tree.process_frame
	return Sim.ok({"x": p.x, "y": p.y})


## Presses at `from`, moves in steps, releases at `to`. Each is a node name/path or [x, y].
static func drag(tree: SceneTree, from: Variant, to: Variant, steps: int = 8) -> Dictionary:
	var a: Variant = point(tree, from)
	var b: Variant = point(tree, to)
	if a is String:
		return Sim.fail(a)
	if b is String:
		return Sim.fail(b)
	steps = maxi(1, steps)
	mouse_move(tree, a, 0)
	await tree.process_frame
	mouse_button(tree, a, MOUSE_BUTTON_LEFT, true)
	await tree.process_frame
	for i in range(1, steps + 1):
		mouse_move(tree, (a as Vector2).lerp(b, float(i) / steps), MOUSE_BUTTON_MASK_LEFT)
		await tree.process_frame
	mouse_button(tree, b, MOUSE_BUTTON_LEFT, false)
	await tree.process_frame
	return Sim.ok()


static func mouse_move(tree: SceneTree, p: Vector2, mask: int) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	ev.set("button_mask", mask)
	tree.root.push_input(ev, true)


static func mouse_button(tree: SceneTree, p: Vector2, button: MouseButton, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = p
	ev.global_position = p
	ev.button_index = button
	ev.pressed = pressed
	ev.set("button_mask", (1 << (button - 1)) if pressed else 0)
	tree.root.push_input(ev, true)
