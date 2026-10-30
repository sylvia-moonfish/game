extends Control
## The sheet of denial reason stickers at the desk's bottom right (plan step B5): one sticker
## per reason in data/reasons.csv, always there. While a worker is at the counter the player
## drags one onto the application (scenes/gameplay.gd does the dragging); otherwise the sheet
## is dimmed. Placeholder box and place until there is art.

## The player took a sticker off the sheet.
signal grabbed(reason: String)

const ReasonSticker := preload("res://scenes/reason_sticker.gd")
## The sheet, in desk pixels.
const RECT := Rect2(316, 186, 140, 122)
const GAP := 2

var _usable := true


func _ready() -> void:
	name = "StickerSheet"
	position = RECT.position
	size = RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := Panel.new()
	sheet.name = "SheetBox"
	sheet.size = RECT.size
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	for id in GameData.pickable_reasons():
		var sticker := ReasonSticker.make(str(id))
		sticker.grabbed.connect(func(r: String): grabbed.emit(r))
		add_child(sticker)
	_lay_out.call_deferred()


## Usable while a worker is at the counter; dimmed and still otherwise. Names follow the
## current language.
func refresh(s: GameState) -> void:
	_usable = s.phase == "intake" and s.called
	modulate = Color(1, 1, 1, 1.0 if _usable else 0.35)
	for sticker in _stickers():
		sticker.mouse_filter = Control.MOUSE_FILTER_STOP if _usable else Control.MOUSE_FILTER_IGNORE
		sticker.relabel()
	_lay_out()


## Stickers one under another, left-aligned, from the sheet's top.
func _lay_out() -> void:
	var y := GAP + 2.0
	for sticker in _stickers():
		sticker.relabel()
		sticker.position = Vector2(GAP + 2, y)
		sticker.center = sticker.position + sticker.size / 2
		y += sticker.size.y + GAP


func _stickers() -> Array:
	return get_children().filter(func(c): return c is ReasonSticker)
