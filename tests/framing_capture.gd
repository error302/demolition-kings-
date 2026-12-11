extends SceneTree

# Windowed helper for framing reviews. It renders one briefing or one live site
# at a requested window size and writes a PNG outside the project.
# Usage: godot --path . --script res://tests/framing_capture.gd -- \
#            --site=28 --mode=briefing|game --size=540x1170 --out=<path>
#
# The headless display server draws no picture, so a headless run instead
# verifies the briefing layout in code: it lays the briefing out at
# 1170x540 and 540x1170 (or at --size when given) and fails if any text
# block or button overlaps another, spills out of its panel, or needs the
# panel's clip guard. A headless pass therefore means the layout fits.
# A headless run with any mode other than briefing fails: it cannot draw
# a picture or a live site, so it must not silently verify the briefing
# instead and report a pass for a check that never ran.

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Briefing := preload("res://scripts/ui/contract_briefing.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")

var _out := ""
var _mode := "briefing"
var _site := 28
var _site_given := false
var _scene := ""
var _save_path := ""
var _size_given := Vector2i.ZERO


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
			"site":
				_site = int(parts[1])
				_site_given = true
			"scene": _scene = parts[1]
			"size":
				var extent := parts[1].split("x")
				if extent.size() == 2:
					_size_given = Vector2i(int(extent[0]), int(extent[1]))
					DisplayServer.window_set_size(_size_given)
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		if _mode != "briefing":
			print("FAIL framing_capture headless: --mode=", _mode,
				" cannot run headless (headless draws no picture and no live site). ",
				"Use --mode=briefing for the layout check, or run windowed for a capture.")
			Save.remove_files(_save_path)
			quit(1)
			return
		var ok := await _verify()
		Save.remove_files(_save_path)
		quit(0 if ok else 1)
		return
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


func _verify() -> bool:
	# A plain headless run verifies the King's Contract, found by id so that
	# a catalog change cannot make it quietly check the wrong contract.
	if not _site_given:
		var found := -1
		for index in range(Catalog.SPECS.size()):
			if Catalog.SPECS[index].id == "kings_contract":
				found = index
				break
		if found < 0:
			print("FAIL framing_capture headless: contract id 'kings_contract' not found in catalog; cannot run the default briefing check")
			return false
		_site = found
	var sizes: Array[Vector2i] = [Vector2i(1170, 540), Vector2i(540, 1170)]
	if _size_given != Vector2i.ZERO:
		sizes = [_size_given]

	root.size = sizes[0]
	await process_frame
	var briefing := Briefing.new()
	root.add_child(briefing)
	briefing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	briefing.present(Catalog.SPECS[_site], "Potential earnings   64–220 coins", false)

	# Every text block and button by name. Panel rows are the controls
	# inside _details; the rest belong to the header.
	var controls := {
		"district": briefing.get("_district_label"),
		"title": briefing.get("_title_label"),
		"machine": briefing.get("_machine_label"),
		"back_button": briefing.get("_back_button"),
		"tutorial": briefing.get("_tutorial_label"),
		"earned": briefing.get("_earned_label"),
		"start_button": briefing.get("_start_button"),
	}
	for i: int in range(briefing.get("_objective_labels").size()):
		controls["objective%d" % i] = briefing.get("_objective_labels")[i]
	for i: int in range(briefing.get("_objective_stars").size()):
		controls["star%d" % i] = briefing.get("_objective_stars")[i]
	var details: Control = briefing.get("_details")
	var names := controls.keys()

	var failures := 0
	for size: Vector2i in sizes:
		root.size = size
		await process_frame
		briefing.layout(Rect2(Vector2.ZERO, Vector2(size)), size.y > size.x)
		# The briefing fits itself in a deferred pass; wait until that
		# pass has started and finished, with a bound so a stuck pass
		# fails the checks below instead of hanging the run.
		var fitting_seen := false
		for index in range(30):
			await process_frame
			fitting_seen = fitting_seen or bool(briefing.get("_fitting"))
			if fitting_seen and not bool(briefing.get("_fitting")):
				break
		await process_frame
		var panel := details.get_global_rect()
		var problems: Array[String] = []

		# No two controls may overlap.
		for a: int in range(names.size()):
			for b: int in range(a + 1, names.size()):
				var shared := (controls[names[a]] as Control).get_global_rect() \
					.intersection((controls[names[b]] as Control).get_global_rect())
				if shared.size.x > 1.0 and shared.size.y > 1.0:
					problems.append("%s overlaps %s (%s)" % [names[a], names[b], shared])

		# The panel must stay on screen and fit without its clip guard.
		if not Rect2(Vector2.ZERO, Vector2(size)).encloses(panel):
			problems.append("details panel %s escapes screen %s" % [panel, Rect2(Vector2.ZERO, Vector2(size))])
		if details.clip_contents:
			problems.append("details panel clips its contents (text does not fit)")

		for name: String in names:
			var control := controls[name] as Control
			if details.is_ancestor_of(control) \
					and not panel.grow(1.0).encloses(control.get_global_rect()):
				problems.append("%s spills out of the details panel %s" % [name, control.get_global_rect()])
			var label := control as Label
			if label != null and label.size.y < label.get_combined_minimum_size().y - 1.0:
				problems.append("%s is %.1f tall but its text needs %.1f" % [
					name, label.size.y, label.get_combined_minimum_size().y])

		for problem: String in problems:
			print("  FAIL ", size, " ", problem)
		if problems.is_empty():
			print("  PASS ", size, " tier=", briefing.get("_tier"))
		failures += problems.size()

	root.remove_child(briefing)
	briefing.free()
	if failures == 0:
		print("BRIEFING LAYOUT PASS site=", _site, " id=", Catalog.SPECS[_site].id, " sizes=", sizes)
		return true
	print("BRIEFING LAYOUT FAILURES: ", failures)
	return false
