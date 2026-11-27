---
summary: Things learnt the hard way in this project, Godot behaviours that broke scenes or tests and the fix for each, plus the engine, rendering and font settings to keep.
keywords: [gotchas, tween, move_child, parent node is busy, call_deferred, headless, timer, JSON integers, rng_state, font, Galmuri, pixel, renderer, 640x360, 함정, 폰트]
---
# Godot notes

## Engine and rendering
- Godot 4.7.x, the standard build (not .NET). Typed GDScript only. Godot 4 APIs, never Godot 3 ones (`await` not `yield`, `FileAccess` not `File`).
- Compatibility renderer, 640×360 pixel-art base resolution (decided by the user), `viewport` stretch with integer scaling, nearest-neighbour filtering, 2D pixel snapping.
- Enlarging a card or paper grows the box, not the text: the font stays on its pixel grid. Nothing is tilted, which would break the pixels.

## Font
- Galmuri (SIL OFL 1.1, license in `assets/fonts/galmuri/LICENSE.txt`; the OFL notice must go in the game's credits).
- `Galmuri11.ttf` is the default via `ui/theme.tres` at size 12; `Galmuri11-Bold.ttf` is for titles.
- Use only multiples of 12 (12, 24, 36) so glyphs stay on the pixel grid.
- Font imports use antialiasing 0, hinting 0, subpixel positioning 0. Keep those for any new font.
- `.woff2` doesn't load in this Godot build; use `.ttf`.

## Scenes
- **Create a tween on the node it animates** (`face.create_tween()`, the afternoon screen's own `create_tween()`), so it dies with that node.
- **"Parent node is busy... move_child() failed":** a hovered control gets `mouse_exited` while its scene leaves the tree. Reorder children through `call_deferred`.
- **Freeing a node:** call `queue_free()` before `remove_child()`, everywhere. Taking a node out of the tree can set off its handlers (a `mouse_exited`), which can then tell it is going with `is_queued_for_deletion()`. `tests/test_code_rules.gd` fails on a `queue_free()` in the line right after a `remove_child(`.
- **A lambda over several lines inside a dictionary literal** does not parse well; write a helper function.

## State and files
- JSON has no integers. `Snapshot.normalize()` turns whole-number floats back into ints, so always load through `Snapshot.read()`.
- `rng_state` is stored as a String, because 64-bit values don't survive as JSON numbers.

## Tests
- UI tests run headless: wait for an animation by time (`tree.create_timer(0.05).timeout`), not by counting frames.
- A node that moves in its parent's order (a pulled staff card) is found by name (`node("StaffCard0")`), not by index.
- Hand cards are gripped at their visible top (`_grip`), because their centres are below the screen.

## Shell (Windows, Git Bash)
- A long heredoc with Korean sometimes fails to parse. Write the script or the commit message to a file and run that (`git commit -F file`).
