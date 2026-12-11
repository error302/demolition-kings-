extends SceneTree

# Windowed helper for framing reviews. It renders one briefing or one live site
# at a requested window size and writes a PNG outside the project.
# Usage: godot --path . --script res://tests/framing_capture.gd -- \
#            --site=28 --mode=briefing|game --size=540x1170 --out=<path>

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Briefing := preload("res://scripts/ui/contract_briefing.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")

var _out := ""
var _mode := "briefing"
var _site := 28
var _scene := ""
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("capture")
	Save.override_path = _save_path
	for argument: String in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"out": _out = parts[1]
			"mode": _mode = parts[1]
			"site": _site = int(parts[1])
			"scene": _scene = parts[1]
			"size":
				var extent := parts[1].split("x")
				if extent.size() == 2:
					DisplayServer.window_set_size(Vector2i(int(extent[0]), int(extent[1])))
	_run.call_deferred()


func _run() -> void:
	if _out.is_empty():
		Save.remove_files(_save_path)
		quit(2)
		return
	var viewport := root
	viewport.size = DisplayServer.window_get_size()
	for index in range(4):
		await process_frame
	var spec := Catalog.SPECS[_site]
	if _mode == "briefing":
		var briefing := Briefing.new()
		viewport.add_child(briefing)
		briefing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		briefing.present(spec, "Potential earnings   64–220 coins", false)
		await process_frame
		var frame := Rect2(Vector2.ZERO, Vector2(viewport.size))
		briefing.layout(frame, viewport.size.y > viewport.size.x)
	else:
		change_scene_to_file(_scene if not _scene.is_empty() else Catalog.SPECS[_site].scene_path)
		await scene_changed
		for index in range(12):
			await process_frame
		# A console launch can steal focus and pause the attempt; resume it for the frame.
		if paused:
			current_scene._set_paused(false)
	for index in range(40):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	print("CAPTURED ", image.get_size(), " → ", _out, " exit ", image.save_png(_out))
	Save.remove_files(_save_path)
	quit(0)
