extends SceneTree
## Headless test runner:  python tools/gd.py test [FILTER]
## (or: godot --headless --path . --script res://tests/run_tests.gd -- FILTER)
## Runs every test_* method of every res://tests/test_*.gd, each on a fresh instance.
## A runtime error inside a test prints "SCRIPT ERROR"; gd.py treats that as a failure too.


func _initialize() -> void:
	var filter := " ".join(OS.get_cmdline_user_args())
	var total := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd"):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			total += 1
			failed += 1
			print("FAIL  %s: the file doesn't load (see the SCRIPT ERROR above)" % file.get_basename())
			continue
		for m in script.get_script_method_list():
			var test_name := str(m["name"])
			var full := "%s:%s" % [file.get_basename(), test_name]
			if not test_name.begins_with("test_") or (filter != "" and filter not in full):
				continue
			total += 1
			var suite: Object = script.new()
			suite.call(test_name)
			var failures: PackedStringArray = suite.get("failures")
			if failures.is_empty():
				print("ok    ", full)
			else:
				failed += 1
				print("FAIL  ", full)
				for f in failures:
					print("        ", f)
	print("\n%d passed, %d failed" % [total - failed, failed])
	quit(1 if failed > 0 or total == 0 else 0)
