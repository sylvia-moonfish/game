class_name Sim
extends RefCounted
## Game rules, as static functions on a GameState. No nodes, no rendering and no real time:
## state changes only through these, driven by actions and ticks, so the same seed and the
## same actions always give the same result.
##
## Functions that can be refused return ok() or fail(). Validate before changing anything,
## so a failed call leaves the state untouched.
##
## Tuning values come from GameData (data/*.csv) and are copied into the state when a day
## starts, so a saved state never depends on the current files.


## Simulation ticks per second of real time. Patience is counted in ticks.
const TICKS_PER_SECOND := 10
## The desk in pixels. Document positions are centres in desk pixels. DeskArea in
## scenes/gameplay.gd has this size.
const DESK_SIZE := Vector2i(460, 312)
## Documents and the notebook may hang off the desk's edge, but at least this many pixels of
## them, across and down, stay on it so the player can grab them again. The scenes hold them
## to this while dragging; whatever is off the desk is cut off at its edge.
const KEEP_ON_DESK := 24
## The scroll (두루마리) with what was said at the counter: its id on the desk, while it is out
## of its place at the desk's edge. Its x, y in `desk` are the middle of its head, since it
## grows downward as lines are added. Pulled up to read, its head may go this far above the desk.
const SCROLL := "scroll"
const SCROLL_REACH := 4000
## The line in the scroll where a worker says they don't have a document.
const LACKS_LINE := "reply.lacks"
## The player's question in the scroll, asking for documents.
const ASK_LINE := "ask.documents"
## Where the handed-over pile lands, before balance.csv's pile_spread_x / pile_spread_y.
const PILE_CENTER := Vector2i(230, 170)
## The notebook (수첩) of basic rules: its id on the desk, and its size there, the same closed
## (the cover) and open (one page), so opening it never moves it. scenes/desk_notebook.gd
## draws it at this size.
const NOTEBOOK := "notebook"
const NOTEBOOK_SIZE := Vector2i(168, 196)
## The job application (GameData.STAMPED_DOCUMENT) has a fixed size, with a box near its
## bottom for the stamp. The box, and where a stamp lands, are in pixels from the
## application's centre. A stamp counts when at least balance.csv's
## stamp_min_overlap_percent of its mark (STAMP_MARK) lies in the box; otherwise it is not made.
const APPLICATION_SIZE := Vector2i(156, 108)
const STAMP_BOX := Rect2i(-32, 22, 64, 28)
const STAMP_MARK := Vector2i(48, 20)


static func ok(extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true}
	r.merge(extra)
	return r


static func fail(message: String) -> Dictionary:
	return {"ok": false, "error": message}


static func new_game(seed_value: int) -> GameState:
	var s := GameState.create(seed_value)
	s.reputation = GameData.balance("reputation_start")
	s.missions = GameData.missions().map(func(m): return {"id": m["id"], "lot": m["lot"], "work": m["work"], "progress": 0})
	start_day(s)
	return s


## Sends worker `worker` (one of today's staff) to mission `mission` in the afternoon (배치). A
## worker already sent somewhere moves there. A finished mission takes nobody.
static func assign(s: GameState, worker: int, mission: String) -> Dictionary:
	if s.phase != "afternoon":
		return fail("Workers are sent out in the afternoon.")
	if not s.hired.any(func(w): return w["id"] == worker):
		return fail("Worker #%d isn't on today's staff." % worker)
	var m := find_mission(s, mission)
	if m.is_empty():
		return fail("There is no mission '%s'." % mission)
	if not takes_workers(s, mission):
		return fail("'%s' is already built." % mission)
	s.dispatch = s.dispatch.filter(func(d): return d["worker"] != worker)
	s.dispatch.append({"worker": worker, "mission": mission})
	return ok()


## Takes worker `worker` off the mission they were sent to; they wait with the others again.
static func unassign(s: GameState, worker: int) -> Dictionary:
	if s.phase != "afternoon":
		return fail("Workers are sent out in the afternoon.")
	if not is_sent(s, worker):
		return fail("Worker #%d isn't sent anywhere." % worker)
	s.dispatch = s.dispatch.filter(func(d): return d["worker"] != worker)
	return ok()


## The mission with id `id`, or {}.
static func find_mission(s: GameState, id: String) -> Dictionary:
	for m in s.missions:
		if m["id"] == id:
			return m
	return {}


## The mission on place `lot` of the village map, or {}.
static func mission_at(s: GameState, lot: int) -> Dictionary:
	for m in s.missions:
		if m["lot"] == lot:
			return m
	return {}


## Whether mission `mission` takes workers: it is there and not built yet. assign() refuses by
## this, and the afternoon screen frames a place by it.
static func takes_workers(s: GameState, mission: String) -> bool:
	var m := find_mission(s, mission)
	return not m.is_empty() and mission_stage(m) != "done"


## Whether worker `worker` is sent to a mission.
static func is_sent(s: GameState, worker: int) -> bool:
	return s.dispatch.any(func(d): return d["worker"] == worker)


## The ids of the workers sent to `mission`, in the order sent.
static func crew(s: GameState, mission: String) -> Array:
	return s.dispatch.filter(func(d): return d["mission"] == mission).map(func(d): return d["worker"])


## The afternoon's result as it stands: for each mission someone is sent to, in the missions'
## order, {"mission", "added", "progress", "work", "built"}. "added" is the progress its crew
## adds (balance.csv work_per_worker each, for now; no more than the work left), "progress" is
## after that, and "built" whether that finishes it. The afternoon screen draws its bars from
## this, end_afternoon() adds it, and the day's report tells it (day_report), so the three agree.
static func afternoon_result(s: GameState) -> Array:
	var result := []
	for m in s.missions:
		var workers := crew(s, m["id"]).size()
		if workers == 0:
			continue
		var added: int = mini(workers * GameData.balance("work_per_worker"), maxi(0, m["work"] - m["progress"]))
		result.append(_work_line(m, added, m["progress"] + added))
	return result


## One mission's line of the afternoon's result, for afternoon_result() before the work is
## added and for the report after it: `added` brought it to `progress`. Built today
## means the work reached what it needs by this addition, not before it; said only here.
static func _work_line(m: Dictionary, added: int, progress: int) -> Dictionary:
	return {"mission": m["id"], "added": added, "progress": progress, "work": m["work"],
		"built": progress >= m["work"] and progress - added < m["work"]}


## How a mission's place on the map stands: "open" (no progress yet), "building" or "done".
static func mission_stage(m: Dictionary) -> String:
	if m["progress"] >= m["work"]:
		return "done"
	return "building" if m["progress"] > 0 else "open"


## Opens the morning intake of s.day with that day's values from data/days.csv and a new
## queue of workers. The numbers of workers come from roll_visitors(); then low reputation
## takes away qualified workers (lost_visitors), which may leave fewer than the slots.
static func start_day(s: GameState) -> void:
	var row := GameData.day_row(s.day)
	var counts := roll_visitors(s, row)
	var unqualified: int = counts["unqualified"]
	var qualified := maxi(0, counts["visitors"] - unqualified - lost_visitors(s.reputation))
	s.phase = "intake"
	s.reputation_at_start = s.reputation
	s.slots = row["slots"]
	s.counter = row["counter"]
	s.visitors = qualified + unqualified
	s.queue = WorkerGen.make_queue(s, s.visitors, unqualified, s.slots, row["early_unqualified"])
	s.called = false
	s.patience_left = 0
	s.reply = ""
	s.reply_reasons = []
	_clear_judgement(s)
	_clear_documents(s)
	s.hired = []
	s.dispatch = []
	s.work_done = []
	s.verdicts = []
	s.end_reasons = []
	s.unseen = 0
	s.add_event("Intake opened: %d slots, counter %d, %d visitors." % [s.slots, s.counter, s.visitors])
	check_intake_end(s)


## Closes the booth once the day's work is over, and the afternoon (오후 인력 배치) begins.
static func close_booth(s: GameState) -> Dictionary:
	if s.phase != "intake_over":
		return fail("The booth can close only when the morning intake is over.")
	s.phase = "afternoon"
	return ok({"phase": s.phase})


## Ends the afternoon: each mission someone was sent to gains the progress its crew adds
## (afternoon_result; what would go past the work needed is lost), noted in `work_done`, and
## the 하루 끝 알림 is on the desk.
static func end_afternoon(s: GameState) -> Dictionary:
	if s.phase != "afternoon":
		return fail("The afternoon starts once the booth is closed.")
	var result := afternoon_result(s)
	s.work_done = result.map(func(r): return {"mission": r["mission"], "added": r["added"]})
	for r in result:
		find_mission(s, r["mission"])["progress"] = r["progress"]
	s.phase = "report"
	return ok({"phase": s.phase, "work_done": s.work_done.duplicate(true)})


## Moves on from the 하루 끝 알림 (phase "report", or "intake_over" to skip it) to the next day's
## morning intake.
## Days never run out; days past the last row of days.csv use that row. The day's records
## (verdicts, hired) are not kept.
static func next_day(s: GameState) -> Dictionary:
	if s.phase not in ["intake_over", "report"]:
		return fail("The day is not over yet; finish the morning intake first.")
	s.day += 1
	start_day(s)
	return ok({"day": s.day, "visitors": s.visitors, "phase": s.phase})


## Lets `ticks` pass. Only the called worker's patience runs down; when it runs out, they leave.
static func advance(s: GameState, ticks: int) -> void:
	for _i in ticks:
		s.total_ticks += 1
		if s.phase == "intake" and s.called:
			s.patience_left -= 1
			if s.patience_left <= 0:
				worker_leaves(s)
			else:
				_note_patience(s)


## Writes in the scroll what the called worker says as their patience runs out, once per stage.
static func _note_patience(s: GameState) -> void:
	var stage := patience_stage(s)
	if stage in ["nervous", "angry"] and "patience." + stage not in s.dialogue:
		s.dialogue.append("patience." + stage)


## Calls the front worker to the counter (the bell). Their puzzle starts and their patience
## starts running down. They hand their documents over in a rough pile (pile_documents).
static func call_next(s: GameState) -> Dictionary:
	if s.phase != "intake":
		return fail("Calling happens only during the morning intake.")
	if s.queue.is_empty():
		return fail("No worker is waiting.")
	if s.called:
		return fail("Worker #%d is already at the counter." % s.queue[0]["id"])
	s.called = true
	s.patience_left = int(s.queue[0]["patience"])
	s.reply = ""
	s.reply_reasons = []
	pile_documents(s)
	return ok({"id": s.queue[0]["id"]})


## Puts the called worker's documents on the desk as a pile, as if tossed over: in a random
## order, each a little off PILE_CENTER.
static func pile_documents(s: GameState) -> void:
	var ids: Array = []
	for doc in GameData.documents():
		if s.queue[0]["documents"].has(doc["id"]):
			ids.append(doc["id"])
	for i in range(ids.size() - 1, 0, -1):
		var j := s.roll(0, i)
		var t: Variant = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	var sx := GameData.balance("pile_spread_x")
	var sy := GameData.balance("pile_spread_y")
	_clear_documents(s)
	for i in ids.size():
		s.desk.append({"doc": ids[i], "x": PILE_CENTER.x + s.roll(-sx, sx), "y": PILE_CENTER.y + s.roll(-sy, sy)})


## Moves a document on the desk to (x, y), its new centre in desk pixels, and puts it on top
## of the others. The player drags documents around; where they end up is part of the state.
## The centre may be off the desk, as far as KEEP_ON_DESK allows for the biggest thing on it
## (the notebook); the scene keeps each document to its own size.
## The notebook moves the same way at any time; dragged out of its tray, it lands on the desk
## closed, at (x, y) or just far enough in for the whole cover to be on the desk.
## The scroll comes out of its place the same way while a worker is at the counter.
static func move_document(s: GameState, doc: String, x: int, y: int) -> Dictionary:
	if doc != NOTEBOOK:
		var refused := _check_judging(s)
		if refused != "":
			return fail(refused)
		if doc != SCROLL and _desk_index(s, doc) < 0:
			return fail("'%s' is not on the desk." % doc)
	var reach := NOTEBOOK_SIZE / 2 - Vector2i.ONE * KEEP_ON_DESK
	var top := -SCROLL_REACH if doc == SCROLL else -reach.y
	if x < -reach.x or y < top or x > DESK_SIZE.x + reach.x or y > DESK_SIZE.y + reach.y:
		return fail("(%d, %d) is too far off the desk (%d x %d)." % [x, y, DESK_SIZE.x, DESK_SIZE.y])
	if doc == NOTEBOOK and s.notebook["place"] == "tray":
		s.notebook["place"] = "desk"
		s.notebook["open"] = false
		# It grows from its tray size to full size; keep all of it on the desk.
		var half := NOTEBOOK_SIZE / 2
		x = clampi(x, half.x, DESK_SIZE.x - half.x)
		y = clampi(y, half.y, DESK_SIZE.y - half.y)
	var at := _desk_index(s, doc)
	if at >= 0:
		s.desk.remove_at(at)
	s.desk.append({"doc": doc, "x": x, "y": y})
	return ok()


## Puts the notebook back in its tray at the desk's edge, small and closed. It keeps its page.
static func store_notebook(s: GameState) -> Dictionary:
	if s.notebook["place"] != "desk":
		return fail("The notebook is already in its tray.")
	s.desk.remove_at(_desk_index(s, NOTEBOOK))
	s.notebook["place"] = "tray"
	s.notebook["open"] = false
	return ok()


## Puts the scroll back in its place at the desk's edge, only its head showing.
static func store_scroll(s: GameState) -> Dictionary:
	var at := _desk_index(s, SCROLL)
	if at < 0:
		return fail("The scroll is already in its place.")
	s.desk.remove_at(at)
	return ok()


## Opens the notebook lying closed on the desk, on top of everything, at the page it was left
## at, right where it lies. It can be read at any time, with or without a worker at the counter.
static func open_notebook(s: GameState) -> Dictionary:
	if s.notebook["place"] != "desk":
		return fail("Drag the notebook out of its tray onto the desk first.")
	if s.notebook["open"]:
		return fail("The notebook is already open.")
	s.desk.append(s.desk.pop_at(_desk_index(s, NOTEBOOK)))
	s.notebook["open"] = true
	return ok()


## Closes the open notebook. It stays on the desk as its cover.
static func close_notebook(s: GameState) -> Dictionary:
	if not s.notebook["open"]:
		return fail("The notebook is not open.")
	s.notebook["open"] = false
	return ok()


## Turns the open notebook to `page` (0 is page 1; data/notebook.csv lists the pages).
static func turn_notebook_page(s: GameState, page: int) -> Dictionary:
	if not s.notebook["open"]:
		return fail("Open the notebook before turning its pages.")
	var pages := GameData.notebook_pages().size()
	if page < 0 or page >= pages:
		return fail("The notebook has pages 0 to %d, not %d." % [pages - 1, page])
	s.notebook["page"] = page
	return ok()


static func _desk_index(s: GameState, doc: String) -> int:
	for i in s.desk.size():
		if s.desk[i]["doc"] == doc:
			return i
	return -1


## Takes the worker's documents off the desk, and puts the scroll back in its place. The
## notebook stays.
static func _clear_documents(s: GameState) -> void:
	s.desk = s.desk.filter(func(d): return d["doc"] == NOTEBOOK)


## The called worker ran out of patience (참지 못하고 떠남): graded like a denial with no reason,
## whatever was stamped. The counter is untouched and nobody is hired.
static func worker_leaves(s: GameState) -> void:
	var w: Dictionary = s.queue.pop_front()
	s.verdicts.append({"worker": w, "stamp": s.stamp, "reason": "", "outcome": "left"})
	s.add_event("Worker #%d ran out of patience and left." % w["id"])
	change_reputation(s, -GameData.balance("reputation_wrong_denial"))
	_next_worker(s)
	s.reply = "left"


## "calm", "nervous" or "angry" for the called worker (balance.csv nervous_percent and
## angry_percent); "" when nobody is at the counter. The screen shows patience only this way.
static func patience_stage(s: GameState) -> String:
	if not s.called or s.queue.is_empty():
		return ""
	var left_percent := 100.0 * s.patience_left / maxi(1, int(s.queue[0]["patience"]))
	if left_percent <= GameData.balance("angry_percent"):
		return "angry"
	if left_percent <= GameData.balance("nervous_percent"):
		return "nervous"
	return "calm"


## Asks the worker at the counter for the documents missing from what they handed in
## (서류 요청). The question and their reply go in the scroll (s.dialogue), and the reply in
## s.reply for the screen:
##   "all_there"  nothing was missing; they are put out and lose ask_patience_seconds.
##   "provided"   they forgot it and hand it over now (it lands on the desk). Their answer
##                already counted it, so this changes only what can be seen and pointed at.
##   "lacks"      they don't have it, and stay. That line in the scroll is the evidence for a
##                denial (GameData.evidence). Asked again, they are put out the same way.
static func ask_documents(s: GameState) -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	var w: Dictionary = s.queue[0]
	s.dialogue.append(ASK_LINE)
	var missing := GameData.documents().filter(func(d): return not w["documents"].has(d["id"]))
	if missing.is_empty() or (LACKS_LINE in s.dialogue and w.get("held", {}).is_empty()):
		s.reply = "all_there" if missing.is_empty() else "lacks"
		s.dialogue.append("reply." + s.reply)
		s.patience_left = maxi(1, s.patience_left - GameData.balance("ask_patience_seconds") * TICKS_PER_SECOND)
		_note_patience(s)
		s.add_event("Worker #%d had no more to hand in." % w["id"])
		return ok({"reply": s.reply})
	var held: Dictionary = w.get("held", {})
	if not held.is_empty():
		var sx := GameData.balance("pile_spread_x")
		var sy := GameData.balance("pile_spread_y")
		for doc_id in held:
			w["documents"][doc_id] = held[doc_id]
			s.desk.append({"doc": doc_id, "x": PILE_CENTER.x + s.roll(-sx, sx), "y": PILE_CENTER.y + s.roll(-sy, sy)})
		w["held"] = {}
		s.reply = "provided"
		s.dialogue.append("reply.provided")
		s.add_event("Worker #%d handed over %s." % [w["id"], ", ".join(PackedStringArray(held.keys()))])
		return ok({"reply": s.reply})
	s.reply = "lacks"
	s.dialogue.append(LACKS_LINE)
	s.add_event("Worker #%d has no %s." % [w["id"], ", ".join(PackedStringArray(missing.map(func(d): return d["id"])))])
	return ok({"reply": s.reply})


## Stamps the front worker's application "approve" or "deny", its mark centred (x, y) pixels
## from the application's centre; the mark must overlap the stamp box (STAMP_BOX). Until it
## is handed over the player may stamp again: every mark stays on the paper, and the last
## stamp is the verdict. A denial is right only with evidence found (point_out).
static func stamp(s: GameState, verdict: String, x: int = 0, y: int = 0) -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	if verdict not in ["approve", "deny"]:
		return fail("verdict must be approve or deny, got '%s'." % verdict)
	refused = _check_application(s)
	if refused != "":
		return fail(refused)
	if not stamp_hits_box(x, y):
		return fail("A stamp at (%d, %d) isn't far enough into the stamp box %s on the application." % [x, y, STAMP_BOX])
	s.stamp = verdict
	s.stamps.append({"verdict": verdict, "x": x, "y": y})
	return ok()


## Points the quill (점검 깃펜) at spots `a` and `b` (증거 짚기): a rule's two spots
## (GameData.evidence()) that the worker at the counter really broke. Found, the rule goes
## into s.findings (once); a denial then needs no more. Otherwise nothing changes, and
## "comparable" says whether some rule compares the two at all ("they match") or not (an
## unrelated pair). Every spot must be there to point at: its document on the desk, the notebook
## open at the page with it, or a line said, in the scroll out on the desk.
## Returns ok({"found": true, "rule", "reason"}) or ok({"found": false, "comparable"}).
static func point_out(s: GameState, a: String, b: String) -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	if a == b:
		return fail("Point at two different spots.")
	for spot in [a, b]:
		refused = _spot_unavailable(s, spot)
		if refused != "":
			return fail(refused)
	var w: Dictionary = s.queue[0]
	var comparable := false
	for r in GameData.rules():
		var spots := GameData.evidence(r)
		if spots.size() != 2 or not ((spots[0] == a and spots[1] == b) or (spots[0] == b and spots[1] == a)):
			continue
		comparable = true
		if r["id"] in w["answer"]["broken"]:
			if r["id"] not in s.findings:
				s.findings.append(r["id"])
				s.add_event("Worker #%d: found %s." % [w["id"], r["id"]])
			return ok({"found": true, "rule": r["id"], "reason": r["reason"]})
	return ok({"found": false, "comparable": comparable})


## Why `spot` can't be pointed at now, or "".
static func _spot_unavailable(s: GameState, spot: String) -> String:
	if spot == GameData.CALENDAR_SPOT:
		return ""
	if spot == GameData.NOTEBOOK_SPOT:
		var page: int = s.notebook["page"]
		var pages := GameData.notebook_pages()
		if s.notebook["place"] != "desk" or not s.notebook["open"] or page >= pages.size() or pages[page]["shows"] != "permit_origins":
			return "Open the notebook at the permit origins page to point at it."
		return ""
	if spot.begins_with(GameData.NOTEBOOK_LINE_SPOT):
		var line := spot.trim_prefix(GameData.NOTEBOOK_LINE_SPOT)
		var page: int = s.notebook["page"]
		var pages := GameData.notebook_pages()
		if not GameData.notebook_lines(GameData.rules()).any(func(l): return l["id"] == line):
			return "'%s' is not a line in the notebook." % line
		if s.notebook["place"] != "desk" or not s.notebook["open"] or page >= pages.size() or pages[page]["shows"] != "rules":
			return "Open the notebook at the rules page to point at it."
		return ""
	if spot.begins_with(GameData.SCROLL_SPOT):
		if _desk_index(s, SCROLL) < 0:
			return "Pull the scroll out onto the desk to point at it."
		if spot.trim_prefix(GameData.SCROLL_SPOT) not in s.dialogue:
			return "Nobody said that: '%s'." % spot
		return ""
	var doc_id := spot.get_slice(".", 0)
	var field := spot.get_slice(".", 1)
	if not GameData.documents().any(func(d): return d["id"] == doc_id and d["fields"].any(func(f): return f["id"] == field)):
		return "'%s' is not a spot: a document.field, %s or %s." % [spot, GameData.CALENDAR_SPOT, GameData.NOTEBOOK_SPOT]
	if not s.queue[0]["documents"].has(doc_id):
		return "The %s isn't on the desk." % doc_id
	return ""


## The reason a denial of the front worker gives: the first finding's reason, or "" (사유 없음).
static func finding_reason(s: GameState) -> String:
	for r in GameData.rules():
		if not s.findings.is_empty() and r["id"] == s.findings[0]:
			return r["reason"]
	return ""


## Hands the stamped application over: an approved one to the officer (담당자), a denied one
## back to the worker. `to` is "officer" or "worker"; left out, it follows the stamp. The
## judgement is final and graded (판정 결과), and the worker's other documents go back with
## them. Returns ok({"outcome", "reasons"}); "reasons" are the real problems, which the officer
## tells the player right away after a wrong approval.
static func hand_over(s: GameState, to: String = "") -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	if s.stamp == "":
		return fail("Stamp the application before handing it over.")
	var due := "officer" if s.stamp == "approve" else "worker"
	if to != "" and to != due:
		return fail("An application stamped '%s' goes to the %s, not the %s." % [s.stamp, due, to])
	var w: Dictionary = s.queue.pop_front()
	var reason := finding_reason(s) if s.stamp == "deny" else ""
	var outcome := grade(w, s.stamp, reason)
	if s.stamp == "approve":
		s.counter -= 1
	if outcome == "correct_approval":
		s.hired.append(w)
	s.verdicts.append({"worker": w, "stamp": s.stamp, "reason": reason, "outcome": outcome})
	s.add_event("Worker #%d: %s%s -> %s." % [w["id"], s.stamp, "" if reason == "" else " (%s)" % reason, outcome])
	if outcome == "wrong_denial":
		change_reputation(s, -GameData.balance("reputation_wrong_denial"))
	_next_worker(s)
	s.reply = {"correct_approval": "approved_ok", "wrong_approval": "approved_wrong"}.get(outcome, "denied")
	s.reply_reasons = w["answer"]["reasons"].duplicate() if outcome == "wrong_approval" else []
	return ok({"outcome": outcome, "reasons": w["answer"]["reasons"].duplicate(), "phase": s.phase})


## Ends the morning intake at once if every slot is filled, the counter is used up or no
## worker is left. All the reasons that hold are recorded. Workers still waiting go home
## without a verdict and without touching reputation; only their number is kept.
static func check_intake_end(s: GameState) -> void:
	if s.phase != "intake":
		return
	var reasons: Array = []
	if s.hired.size() >= s.slots:
		reasons.append("slots_full")
	if s.counter <= 0:
		reasons.append("counter_empty")
	if s.queue.is_empty():
		reasons.append("no_workers")
	if reasons.is_empty():
		return
	s.phase = "intake_over"
	s.end_reasons = reasons
	s.unseen = s.queue.size()
	_clear_documents(s)
	s.queue = []
	s.called = false
	s.patience_left = 0
	_clear_judgement(s)
	s.add_event("Intake over (%s). %d sent home unseen." % [", ".join(PackedStringArray(reasons)), s.unseen])
	end_of_day_reputation(s)


## Adds `amount` to the reputation, kept between reputation_min and reputation_max.
static func change_reputation(s: GameState, amount: int) -> void:
	s.reputation = clampi(s.reputation + amount, GameData.balance("reputation_min"), GameData.balance("reputation_max"))


## The day is over (for now, right after the morning intake): a day with no wrong denial,
## counting workers who left, recovers reputation_daily_recovery.
static func end_of_day_reputation(s: GameState) -> void:
	for v in s.verdicts:
		if v["outcome"] in ["wrong_denial", "left"]:
			return
	var before := s.reputation
	change_reputation(s, GameData.balance("reputation_daily_recovery"))
	if s.reputation != before:
		s.add_event("A day without wrong denials: reputation %d -> %d." % [before, s.reputation])


## {"visitors", "unqualified"} for a day row: unqualified from its range, then visitors from
## its range, raised so that the qualified workers (visitors - unqualified) are at least the
## slots. GameData checks that visitors_max leaves room for that.
static func roll_visitors(s: GameState, row: Dictionary) -> Dictionary:
	var unqualified := s.roll(row["unqualified_min"], row["unqualified_max"])
	var lowest := maxi(row["visitors_min"], row["slots"] + unqualified)
	var visitors := s.roll(lowest, maxi(lowest, row["visitors_max"]))
	return {"visitors": visitors, "unqualified": unqualified}


## How many fewer qualified workers come when reputation is `reputation`: one for every
## reputation_per_lost_visitor below reputation_start.
static func lost_visitors(reputation: int) -> int:
	var below := GameData.balance("reputation_start") - reputation
	if below <= 0:
		return 0
	@warning_ignore("integer_division")
	return below / GameData.balance("reputation_per_lost_visitor")


## What the 하루 끝 알림 shows, as data, a summary of the day's work:
##   {"day", "served" (workers called, whatever came of it),
##    "approved_right", "approved_wrong", "denied_right", "denied_wrong", "left" (참지 못하고 떠남),
##    "hired" (slots filled), "hired_names", "reputation_before", "reputation_after"}
## A wrong denial can only be one handed over with no evidence: the quill finds none but true
## reasons, so the number says what they were.
static func day_report(s: GameState) -> Dictionary:
	var count := func(outcome: String) -> int:
		return s.verdicts.filter(func(v): return v["outcome"] == outcome).size()
	return {
		"day": s.day,
		"served": s.verdicts.size(),
		"approved_right": count.call("correct_approval"),
		"approved_wrong": count.call("wrong_approval"),
		"denied_right": count.call("correct_denial"),
		"denied_wrong": count.call("wrong_denial"),
		"left": count.call("left"),
		"hired": s.hired.size(),
		"hired_names": s.hired.map(func(w): return worker_name(w)),
		"reputation_before": s.reputation_at_start,
		"reputation_after": s.reputation,
		# The afternoon's work, as afternoon_result() gave it when the afternoon ended.
		"work": s.work_done.map(func(w): return _work_done_line(s, w)),
	}


## The result line of an entry of `work_done`, read back once the progress is added.
static func _work_done_line(s: GameState, w: Dictionary) -> Dictionary:
	var m := find_mission(s, w["mission"])
	return _work_line(m, w["added"], m["progress"])


## The name a worker gave: the application's, else the ID card's, else "#id" when both
## documents are missing.
static func worker_name(w: Dictionary) -> String:
	for doc in GameData.documents():
		var values: Dictionary = w["documents"].get(doc["id"], {})
		for f in doc["fields"]:
			if f["type"] == "name" and values.get(f["id"]) is Dictionary:
				return GameData.name_text(values[f["id"]])
	return "#%d" % w["id"]


## The 판정 결과 for a worker given a stamp and a reason ("" is 사유 없음):
## "correct_approval", "wrong_approval", "correct_denial" or "wrong_denial".
## A denial is correct only when its reason is one of the worker's real problems (with the
## quill, the reason comes from evidence found, so it always is; none is 사유 없음).
static func grade(w: Dictionary, stamp_value: String, reason: String) -> String:
	var answer: Dictionary = w["answer"]
	if stamp_value == "approve":
		return "correct_approval" if answer["eligible"] else "wrong_approval"
	return "correct_denial" if reason != "" and reason in answer["reasons"] else "wrong_denial"


static func _check_judging(s: GameState) -> String:
	if s.phase != "intake":
		return "Judging happens only during the morning intake."
	if s.queue.is_empty():
		return "No worker is waiting."
	if not s.called:
		return "Call the next worker to the counter first."
	return ""


## Stamps go on the application, so it must have been handed in (a worker
## who forgot it hands it over when asked). "" when it is on the desk.
static func _check_application(s: GameState) -> String:
	if not s.queue[0]["documents"].has(GameData.STAMPED_DOCUMENT):
		return "The application hasn't been handed in; ask for it first."
	return ""


## Whether enough of a stamp's mark centred (x, y) from the application's centre lies in the
## stamp box (balance.csv stamp_min_overlap_percent of its area).
static func stamp_hits_box(x: int, y: int) -> bool:
	var inside := Rect2i(Vector2i(x, y) - STAMP_MARK / 2, STAMP_MARK).intersection(STAMP_BOX).get_area()
	return inside * 100 >= GameData.balance("stamp_min_overlap_percent") * STAMP_MARK.x * STAMP_MARK.y


## The stamps and the reason picked for the front worker, gone with their application.
static func _clear_judgement(s: GameState) -> void:
	s.stamp = ""
	s.stamps = []
	s.findings = []
	s.dialogue = []


## Clears the counter after a worker is done, then checks whether the intake is over.
static func _next_worker(s: GameState) -> void:
	s.called = false
	_clear_documents(s)
	s.patience_left = 0
	s.reply = ""
	s.reply_reasons = []
	_clear_judgement(s)
	check_intake_end(s)
