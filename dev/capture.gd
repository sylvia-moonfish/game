extends RefCounted
## Screenshot helper shared by the dev flags and the debug bridge.


## Saves the next rendered frame of `viewport` as a PNG. `crop` (in viewport pixels) is
## optional; `scale` enlarges with nearest-neighbour so pixel art stays sharp.
static func screenshot(viewport: Viewport, path: String, scale: int = 1, crop: Rect2i = Rect2i()) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return Sim.fail("Rendering is off in --headless runs. Run without --headless to take screenshots.")
	await RenderingServer.frame_post_draw
	var img := viewport.get_texture().get_image()
	if img == null or img.is_empty():
		return Sim.fail("The viewport returned no image.")
	if crop.has_area():
		img = img.get_region(crop.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	if scale > 1:
		img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	if err != OK:
		return Sim.fail("Could not save %s: %s" % [path, error_string(err)])
	return Sim.ok({"path": path, "width": img.get_width(), "height": img.get_height()})
