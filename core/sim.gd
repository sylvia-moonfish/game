class_name Sim
extends RefCounted
## Game rules, as static functions on a GameState. No nodes, no rendering and no real time:
## state changes only through these, driven by actions and ticks, so the same seed and the
## same actions always give the same result.
##
## Functions that can be refused return ok() or fail(). Validate before changing anything,
## so a failed call leaves the state untouched.

const NATIONS := ["Korvia", "Ulmark", "Tesh", "Brevon"]
const FIRST_NAMES := ["Anya", "Boris", "Dana", "Emil", "Ilse", "Jonas", "Mira", "Oskar", "Petra", "Viktor"]
const LAST_NAMES := ["Adler", "Brandt", "Kovac", "Lind", "Novak", "Reiss", "Sorel", "Vogt"]
const ENTRANTS_PER_DAY := 8
const PAY_CORRECT := 5
const FINE_WRONG := 10
const CLERK_BONUS := 2 ## Extra pay per correct verdict, per clerk.
const GUARD_FINE_CUT := 5 ## Fine reduction per guard.
const RENT := 20
const ROLES := {"clerk": {"wage": 10}, "guard": {"wage": 15}}
const SCREENS := ["booth", "office"]


static func ok(extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true}
	r.merge(extra)
	return r


static func fail(message: String) -> Dictionary:
	return {"ok": false, "error": message}


static func new_game(seed_value: int) -> GameState:
	var s := GameState.create(seed_value)
	start_day(s)
	return s


static func start_day(s: GameState) -> void:
	s.minute = 0
	s.processed = []
	s.queue = []
	for _i in ENTRANTS_PER_DAY:
		s.queue.append(make_entrant(s))
	s.add_event("Shift opened. %d waiting." % s.queue.size())


static func make_entrant(s: GameState) -> Dictionary:
	var e := {
		"id": s.next_id,
		"name": "%s %s" % [s.pick(FIRST_NAMES), s.pick(LAST_NAMES)],
		"nation": s.pick(NATIONS),
		"expires_day": s.day + s.roll(-6, 30),
	}
	s.next_id += 1
	return e


static func is_admissible(s: GameState, e: Dictionary) -> bool:
	return e["nation"] in s.allowed_nations and int(e["expires_day"]) >= s.day


static func current_entrant(s: GameState) -> Dictionary:
	return s.queue[0] if not s.queue.is_empty() else {}


static func count_role(s: GameState, role: String) -> int:
	return s.staff.filter(func(m): return m["role"] == role).size()


static func judge(s: GameState, approve: bool) -> Dictionary:
	if s.minute >= s.shift_minutes:
		return fail("The shift is over. End the day in the office.")
	if s.queue.is_empty():
		return fail("No one is at the booth.")
	var e: Dictionary = s.queue.pop_front()
	var correct := approve == is_admissible(s, e)
	var delta := 0
	if correct:
		delta = PAY_CORRECT + CLERK_BONUS * count_role(s, "clerk")
		s.reputation += 1
	else:
		delta = -maxi(0, FINE_WRONG - GUARD_FINE_CUT * count_role(s, "guard"))
		s.reputation -= 1
	s.money += delta
	s.processed.append({"id": e["id"], "approved": approve, "correct": correct})
	s.add_event("%s %s: %s (%+d)." % ["Approved" if approve else "Denied", e["name"], "correct" if correct else "WRONG", delta])
	return ok({"correct": correct, "money_delta": delta})


static func advance(s: GameState, ticks: int) -> void:
	for _i in ticks:
		s.total_ticks += 1
		if s.minute < s.shift_minutes:
			s.minute += 1
			if s.minute == s.shift_minutes:
				s.add_event("Shift over. %d still waiting." % s.queue.size())


static func end_day(s: GameState) -> Dictionary:
	var wages := 0
	for m in s.staff:
		wages += int(m["wage"])
	var correct := s.processed.filter(func(v): return v["correct"]).size()
	s.money -= RENT + wages
	s.add_event("Day %d closed: %d/%d correct, rent %d, wages %d, balance %d." % [s.day, correct, s.processed.size(), RENT, wages, s.money])
	if s.money < 0:
		s.status = "bankrupt"
		s.add_event("Bankrupt.")
		return ok({"bankrupt": true})
	s.day += 1
	start_day(s)
	return ok({"bankrupt": false, "day": s.day})


static func hire(s: GameState, role: String) -> Dictionary:
	if role not in ROLES:
		return fail("Unknown role '%s'. Roles: %s." % [role, ", ".join(PackedStringArray(ROLES.keys()))])
	var m := {"id": s.next_id, "role": role, "wage": ROLES[role]["wage"]}
	s.next_id += 1
	s.staff.append(m)
	s.add_event("Hired %s #%d (wage %d)." % [role, m["id"], m["wage"]])
	return ok({"id": m["id"]})


static func fire(s: GameState, id: int) -> Dictionary:
	for i in s.staff.size():
		if int(s.staff[i]["id"]) == id:
			var m: Dictionary = s.staff.pop_at(i)
			s.add_event("Fired %s #%d." % [m["role"], id])
			return ok()
	return fail("No staff member with id %d." % id)


static func goto(s: GameState, screen: String) -> Dictionary:
	if screen not in SCREENS:
		return fail("Unknown screen '%s'. Screens: %s." % [screen, ", ".join(PackedStringArray(SCREENS))])
	s.screen = screen
	return ok()
