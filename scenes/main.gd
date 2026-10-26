extends Control
## Placeholder UI for the first vertical slice: a booth screen and an office screen.
## It only reads Game.state and calls Game.do_action(); it never changes state itself.
## Nodes have fixed names so the debug bridge can find and click them.

var _header: Label
var _booth: VBoxContainer
var _office: VBoxContainer
var _rules: Label
var _entrant: Label
var _staff: Label
var _events: Label


func _ready() -> void:
	var t := Theme.new()
	t.default_font_size = 12
	theme = t
	_build()
	Game.state_changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.name = "Layout"
	margin.add_child(layout)

	_header = _label(layout, "Header")

	_booth = _column(layout, "Booth")
	_rules = _label(_booth, "Rules")
	_entrant = _label(_booth, "Entrant")
	var booth_buttons := _row(_booth, "BoothButtons")
	_button(booth_buttons, "ApproveButton", "Approve", "approve")
	_button(booth_buttons, "DenyButton", "Deny", "deny")
	_button(booth_buttons, "OfficeButton", "Office >", "goto", {"screen": "office"})

	_office = _column(layout, "Office")
	_staff = _label(_office, "Staff")
	var office_buttons := _row(_office, "OfficeButtons")
	_button(office_buttons, "HireClerkButton", "Hire clerk", "hire", {"role": "clerk"})
	_button(office_buttons, "HireGuardButton", "Hire guard", "hire", {"role": "guard"})
	_button(office_buttons, "EndDayButton", "End day", "end_day")
	_button(office_buttons, "BoothButton", "< Booth", "goto", {"screen": "booth"})

	_events = _label(layout, "Events")
	_events.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_events.modulate = Color(1, 1, 1, 0.7)


func _refresh() -> void:
	var s := Game.state
	var over := "" if s.status == "playing" else "   GAME OVER: " + s.status.to_upper()
	_header.text = "Day %d   %s   $%d   Rep %d%s" % [s.day, s.clock_text(), s.money, s.reputation, over]
	_booth.visible = s.screen == "booth"
	_office.visible = s.screen == "office"

	_rules.text = "Rules: admit citizens of %s with an unexpired passport." % ", ".join(PackedStringArray(s.allowed_nations))
	var e := Sim.current_entrant(s)
	if e.is_empty():
		_entrant.text = "The booth is empty."
	else:
		_entrant.text = "Name: %s\nNation: %s\nPassport expires: day %d" % [e["name"], e["nation"], e["expires_day"]]

	var lines := PackedStringArray()
	for m in s.staff:
		lines.append("#%d %s, wage %d" % [m["id"], m["role"], m["wage"]])
	_staff.text = "Staff (rent %d/day):\n%s" % [Sim.RENT, "\n".join(lines) if not lines.is_empty() else "nobody yet"]

	_events.text = "\n".join(PackedStringArray(s.events.slice(-4)))


func _label(parent: Control, node_name: String) -> Label:
	var l := Label.new()
	l.name = node_name
	parent.add_child(l)
	return l


func _column(parent: Control, node_name: String) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.name = node_name
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c


func _row(parent: Control, node_name: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.name = node_name
	parent.add_child(r)
	return r


func _button(parent: Control, node_name: String, text: String, action: String, args: Dictionary = {}) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.pressed.connect(func(): Game.do_action(action, args))
	parent.add_child(b)
	return b
