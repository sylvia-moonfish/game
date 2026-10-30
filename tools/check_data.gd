extends SceneTree
## Runs the game's own checks on locale/*.csv and data/*.csv, and prints the result as one line:
##   CHECK {"ok": true, "errors": [], "missing": ["key (en)", ...]}
## Used by `python tools/gd.py check-data` and the Data Desk.


func _initialize() -> void:
	var texts := Locale.load_files()
	var errors: Array = Array(texts["errors"])
	if texts["ok"]:
		errors.append_array(Array(GameData.load_files()["errors"]))
	print("CHECK ", JSON.stringify({"ok": errors.is_empty(), "errors": errors, "missing": Array(texts["missing"])}))
	quit(0 if errors.is_empty() else 1)
