extends "res://tests/_suite.gd"
## Rules about how the code is written that a reader of the source can check without running
## the game. The reasons are in docs/programmer/code/godot-notes.md and scenes/CLAUDE.md.

## The screens that may reach the Game autoload: the day screen, which runs every action, and
## the pause menu, which stops the clock. Every other script in scenes/ is given what it draws.
const REACHES_GAME := ["gameplay.gd", "pause_menu.gd"]


## The scripts in `dirs`, as paths.
func _scripts(dirs: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for dir in dirs:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				out.append(dir + file)
	return out


## The lines of the script at `path` with their comments taken off (a comment line is left empty,
## so a line's index is still its number less one).
func _code(path: String) -> PackedStringArray:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		lines[i] = "" if lines[i].strip_edges().begins_with("#") else lines[i].get_slice(" #", 0)
	return lines


## A node is queued to be freed before it is taken out of the tree, so what taking it out sets
## off (a mouse_exited, say) can tell it is going (is_queued_for_deletion).
func test_a_node_is_freed_before_it_is_removed() -> void:
	var removes := 0
	for path in _scripts(["res://scenes/", "res://core/", "res://autoload/", "res://ui/", "res://dev/"]):
		var lines := _code(path)
		for i in lines.size() - 1:
			if not lines[i].contains("remove_child("):
				continue
			removes += 1
			check(not lines[i + 1].strip_edges().ends_with("queue_free()"), "%s:%d removes a node and then frees it: call queue_free() first" % [path, i + 1])
	check(removes > 5, "found the removals in code (%d)" % removes)


## A piece of a screen with its own file draws what it is given and tells the day screen what
## the player did with signals; only the day screen runs actions.
func test_only_the_day_screen_runs_actions() -> void:
	var pieces := 0
	for path in _scripts(["res://scenes/"]):
		var file := path.get_file()
		var lines := _code(path)
		for i in lines.size():
			if file != "gameplay.gd":
				check(not lines[i].contains("do_action"), "%s:%d runs an action: emit a signal for the day screen instead" % [path, i + 1])
			if file not in REACHES_GAME:
				check(not lines[i].contains("Game."), "%s:%d reaches Game: take the state from the day screen instead" % [path, i + 1])
		if file not in REACHES_GAME:
			pieces += 1
	check(pieces > 5, "found the pieces (%d)" % pieces)
