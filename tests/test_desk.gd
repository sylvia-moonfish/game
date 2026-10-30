extends "res://tests/_suite.gd"
## The called worker's documents on the desk: tossed over as a pile, moved by the player.
## The notebook also lies on the desk; it has its own tests in test_notebook.gd.


func _docs(w: Dictionary) -> Array:
	return GameData.documents().map(func(d): return d["id"]).filter(func(id): return w["documents"].has(id))


## The worker's documents on the desk, bottom first (without the notebook).
func _papers(s: GameState) -> Array:
	return s.desk.filter(func(d): return d["doc"] != Sim.NOTEBOOK)


func _ids(s: GameState) -> Array:
	return _papers(s).map(func(d): return d["doc"])


func test_calling_puts_the_documents_on_the_desk() -> void:
	var s := Sim.new_game(1)
	check_eq(_papers(s), [], "no documents before anyone is called")
	act(s, "call_next")
	var handed := _docs(s.queue[0])
	var on_desk := _ids(s)
	on_desk.sort()
	handed.sort()
	check_eq(on_desk, handed, "every document handed in, and nothing else")
	var sx := GameData.balance("pile_spread_x")
	var sy := GameData.balance("pile_spread_y")
	for d in _papers(s):
		check(absi(d["x"] - Sim.PILE_CENTER.x) <= sx and absi(d["y"] - Sim.PILE_CENTER.y) <= sy, "%s lands in the pile: %s" % [d["doc"], d])


func test_missing_documents_stay_missing() -> void:
	var s := Sim.new_game(1)
	s.queue[0]["documents"].erase("permit")
	act(s, "call_next")
	check("permit" not in _ids(s), "no permit on the desk")
	check_eq(_papers(s).size(), s.queue[0]["documents"].size(), "the rest are there")


func test_piles_vary() -> void:
	var piles := {}
	var orders := {}
	for seed_value in 30:
		var s := Sim.new_game(seed_value)
		act(s, "call_next")
		piles[JSON.stringify(_papers(s))] = true
		if _papers(s).size() == 3:
			orders[str(_ids(s))] = true
	check(piles.size() > 20, "only %d different piles in 30 seeds" % piles.size())
	check(orders.size() > 2, "only %d different orders" % orders.size())


func test_moving_puts_it_on_top() -> void:
	var s := Sim.new_game(1)
	act(s, "call_next")
	var bottom: String = _papers(s)[0]["doc"]
	var r := act(s, "move_document", {"doc": bottom, "x": 60, "y": 50})
	check_eq(r["ok"], true, "moved")
	check_eq(s.desk[-1], {"doc": bottom, "x": 60, "y": 50}, "on top at the new spot")
	check_eq(_papers(s).size(), _docs(s.queue[0]).size(), "nothing lost")


func test_bad_moves_are_refused() -> void:
	var s := Sim.new_game(1)
	check_eq(act(s, "move_document", {"doc": "permit", "x": 10, "y": 10})["ok"], false, "nobody at the counter")
	act(s, "call_next")
	var doc: String = _papers(s)[0]["doc"]
	var before := state_json(s)
	var reach := Sim.NOTEBOOK_SIZE / 2 - Vector2i.ONE * Sim.KEEP_ON_DESK
	for args in [{"doc": "passport", "x": 10, "y": 10}, {"doc": doc, "x": -reach.x - 1, "y": 10}, {"doc": doc, "x": 10, "y": Sim.DESK_SIZE.y + reach.y + 1}, {"doc": doc}]:
		check_eq(act(s, "move_document", args)["ok"], false, "refused: %s" % args)
	check_eq(state_json(s), before, "state")


func test_documents_may_hang_off_the_edge() -> void:
	var s := Sim.new_game(1)
	act(s, "call_next")
	var doc: String = _papers(s)[0]["doc"]
	check_eq(act(s, "move_document", {"doc": doc, "x": -40, "y": Sim.DESK_SIZE.y + 30})["ok"], true, "centre off the desk")
	check_eq(s.desk[-1], {"doc": doc, "x": -40, "y": Sim.DESK_SIZE.y + 30}, "kept where it was put")


func test_desk_clears_when_the_worker_is_done() -> void:
	var s := Sim.new_game(1)
	act(s, "call_next")
	act(s, "stamp", {"verdict": "deny"})
	act(s, "hand_over")
	check_eq(_papers(s), [], "after handing over")
	act(s, "call_next")
	act(s, "wait", {"ticks": int(s.queue[0]["patience"])})
	check_eq(_papers(s), [], "after the worker leaves")


func test_old_saves_get_a_fixed_pile() -> void:
	var a := Snapshot.base_state({"format": 7, "seed": 2, "state": {"called": true, "patience_left": 300}})
	var b := Snapshot.base_state({"format": 7, "seed": 2, "state": {"called": true, "patience_left": 300}})
	var s: GameState = a["state"]
	check_eq(_papers(s).size(), _docs(s.queue[0]).size(), "documents on the desk")
	check_eq(state_json(s), state_json(b["state"]), "same every time, and no random numbers used")
	var fresh := Sim.new_game(2)
	check_eq(s.rng_state, fresh.rng_state, "random stream untouched")


func test_moves_replay_exactly() -> void:
	var runs: Array = []
	for _run in 2:
		var s := Sim.new_game(5)
		act(s, "call_next")
		act(s, "move_document", {"doc": _papers(s)[0]["doc"], "x": 100, "y": 100})
		act(s, "move_document", {"doc": _papers(s)[0]["doc"], "x": 300, "y": 200})
		runs.append(state_json(s))
	check_eq(runs[0], runs[1], "state")
