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


static func ok(extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true}
	r.merge(extra)
	return r


static func fail(message: String) -> Dictionary:
	return {"ok": false, "error": message}


static func new_game(seed_value: int) -> GameState:
	var s := GameState.create(seed_value)
	s.reputation = GameData.balance("reputation_start")
	start_day(s)
	return s


## Opens the morning intake of s.day with that day's values from data/days.csv and a new
## queue of workers.
static func start_day(s: GameState) -> void:
	var row := GameData.day_row(s.day)
	s.phase = "intake"
	s.slots = row["slots"]
	s.counter = row["counter"]
	s.visitors = row["visitors"]
	s.queue = WorkerGen.make_queue(s, row["visitors"], row["unqualified"])
	s.stamp = ""
	s.reason = ""
	s.hired = []
	s.verdicts = []
	s.end_reasons = []
	s.unseen = 0
	s.add_event("Intake opened: %d slots, counter %d, %d visitors." % [s.slots, s.counter, s.visitors])
	check_intake_end(s)


static func advance(s: GameState, ticks: int) -> void:
	s.total_ticks += ticks


## Stamps the front worker's application "approve" or "deny". Until it is handed over the
## stamp can be changed freely. Stamping "approve" clears the denial reason.
static func stamp(s: GameState, verdict: String) -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	if verdict not in ["approve", "deny"]:
		return fail("verdict must be approve or deny, got '%s'." % verdict)
	s.stamp = verdict
	if verdict == "approve":
		s.reason = ""
	return ok()


## Picks the denial reason for the front worker; "" clears it (사유 없음). Needs a deny stamp.
static func set_reason(s: GameState, reason: String) -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	if s.stamp != "deny":
		return fail("Stamp the application \"deny\" before picking a reason.")
	if reason != "" and reason not in GameData.reasons():
		return fail("Unknown reason '%s'. Reasons: %s." % [reason, ", ".join(GameData.reasons())])
	s.reason = reason
	return ok()


## Hands the stamped application to the NPC: the judgement is final and graded (판정 결과).
## Returns ok({"outcome", "reasons"}); "reasons" are the real problems, which the NPC tells
## the player right away after a wrong approval.
static func hand_over(s: GameState) -> Dictionary:
	var refused := _check_judging(s)
	if refused != "":
		return fail(refused)
	if s.stamp == "":
		return fail("Stamp the application before handing it over.")
	var w: Dictionary = s.queue.pop_front()
	var outcome := grade(w, s.stamp, s.reason)
	if s.stamp == "approve":
		s.counter -= 1
	if outcome == "correct_approval":
		s.hired.append(w)
	s.verdicts.append({"worker": w, "stamp": s.stamp, "reason": s.reason, "outcome": outcome})
	s.add_event("Worker #%d: %s%s -> %s." % [w["id"], s.stamp, "" if s.reason == "" else " (%s)" % s.reason, outcome])
	s.stamp = ""
	s.reason = ""
	check_intake_end(s)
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
	s.queue = []
	s.stamp = ""
	s.reason = ""
	s.add_event("Intake over (%s). %d sent home unseen." % [", ".join(PackedStringArray(reasons)), s.unseen])


## The 판정 결과 for a worker given a stamp and a reason ("" is 사유 없음):
## "correct_approval", "wrong_approval", "correct_denial" or "wrong_denial".
## A denial is correct only when its reason is one of the worker's real problems.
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
	return ""
