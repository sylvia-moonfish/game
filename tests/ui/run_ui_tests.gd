extends RefCounted
## UI test runner. Runs inside the real game (autoloads, scenes, input), headless:
##   python tools/gd.py test      (runs these after the unit tests)
##   godot --headless --path . -- --test-ui[=FILTER]
## Runs every test_* method of every res://tests/ui/test_*.gd on a fresh instance, starting
## each test from the main menu. Test methods may await.


static func run(tree: SceneTree, filter: String) -> int:
	App.quit_suppressed = true
	var total := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests/ui"):
		if not file.begins_with("test_") or not file.ends_with(".gd"):
			continue
		var script: GDScript = load("res://tests/ui/" + file)
		for m in script.get_script_method_list():
			var test_name := str(m["name"])
			var full := "ui/%s:%s" % [file.get_basename(), test_name]
			if not test_name.begins_with("test_") or (filter != "" and filter not in full):
				continue
			total += 1
			Game.new_game(1)
			Game.paused = true
			var start: Dictionary = await App.goto("menu")
			var suite: Object = script.new()
			suite.set("tree", tree)
			if start["ok"]:
				await suite.call(test_name)
			else:
				suite.get("failures").append("Could not open the menu: " + str(start["error"]))
			var failures: PackedStringArray = suite.get("failures")
			if failures.is_empty():
				print("ok    ", full)
			else:
				failed += 1
				print("FAIL  ", full)
				for f in failures:
					print("        ", f)
	print("\n%d passed, %d failed" % [total - failed, failed])
	return 1 if failed > 0 or total == 0 else 0
