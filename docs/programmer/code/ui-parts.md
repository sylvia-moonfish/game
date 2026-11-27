---
summary: The pieces screens are built from and where each lives, the shared colours, fonts and builders in ui/parts.gd, the builders other scripts offer, and the helpers still private to gameplay.gd.
keywords: [ui/parts.gd, Parts, PAPER, EDGE, INK, WOOD, BOLD, flat, outline, paper, box, line, StyleBoxFlat, Label, stamp_face, stamp_body, quill_body, helper, reuse, duplicate, 공용, 중복, 종이색]
---
# UI parts

Read this before building anything on a screen. If a piece here does the job, use it; a new `StyleBoxFlat.new()` in a scene is needed only for a style changed after it is made (`PatienceMark`, the map lots).

## `ui/parts.gd`
Static only. Preload it: `const Parts := preload("res://ui/parts.gd")`. Scripts that extend `desk_document.gd` inherit `Parts`.

| Name | Gives |
|---|---|
| `PAPER`, `EDGE`, `INK` | The paper's fill, its border and the ink of text on it. Light text on a dark box is `PAPER` too. |
| `WOOD` | Stamp handles and the scroll's roller. |
| `BOLD`, `BODY`, `FONT_SIZE` | Galmuri bold and regular, and the size they are drawn at ([[godot-notes]], "Font"). |
| `flat(fill, edge, edge_width)` | A `StyleBoxFlat`: a fill, with a border when `edge` is given. |
| `outline(edge, edge_width)` | A `StyleBoxFlat`: a border with nothing inside. |
| `paper(panel, fill)` | Makes a `Panel` look like paper (`fill`, by default `PAPER`, with `EDGE`). |
| `box(rect, fill, name)` | A plain coloured `Panel` the mouse passes through. |
| `line(parent, name, text, bold)` | A `Label` in `INK`, the mouse passing through, added to `parent`. Wrapping, clipping and alignment are set by the caller. |

A colour used on one screen only stays a constant in that script (`LOT_INK`, `BAR_FILL`, `COVER`).

## Builders in other scripts
| Call | Gives |
|---|---|
| `DeskDocument.stamp_face(verdict, ink)` | A stamp's inked face with its word; the mark on the application and the stamp itself. |
| `DeskStamps.stamp_body(verdict)`, `DeskStamps.quill_body()` | A whole stamp and the quill, on the desk or held at the cursor. |
| `DeskDocument` (`scenes/desk_document.gd`) | Anything dragged about the desk extends it: the drag, `dropped` / `clicked` / `dragged`, `place()`, `center()`, staying on the desk. Override `_lifts_on_press()`, `_fit()`, `_half()`. |

## Still private to `scenes/gameplay.gd`
Used by one screen so far. When a second place needs one, move it to `ui/parts.gd` rather than copying it.

| Function | Does |
|---|---|
| `_red_frame(rect)`, `_flash_evidence(a, b)` | Red frames over everything, joined by a line. |
| `_fade_out(node, seconds)` | Holds, fades, then frees a node. |
| `_shake(face, pivot)` | Wiggles a held tool; counts in its "shakes" meta. |
| `_sync_icons(box, prefix, count)`, `_set_icon` | Keeps a row of exactly `count` named icons. |
| `_top_at(point)`, `_spot_at`, `_spot_rect`, `_field_rect` | What lies under a point on the desk, and where a quill spot is on screen. |
| `_day_button` | A booth button that calls one action (`CloseBoothButton`). |

`scenes/afternoon_screen.gd` has its own `_card_panel`, `_card_line`, `_staff_card`, `_lay_staff_card`: a worker's card (hand, pulled, zoomed) and a crew mark.

`scenes/pause_menu.gd` has its own `_rows`, `_title`, `_button` for a centred column of menu buttons.
