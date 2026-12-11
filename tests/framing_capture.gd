extends SceneTree

# Windowed helper for framing reviews. It renders one briefing or one live site
# at a requested window size and writes a PNG outside the project.
# Usage: godot --path . --script res://tests/framing_capture.gd -- \
#            --site=28 --mode=briefing|game --size=540x1170 --out=<path>
#
# The headless display server draws no picture, so a headless run instead
# verifies one thing in code: at 1170x540 and 540x1170 (or at --size when
# given), no two briefing controls overlap. Guards keep that honest:
# the briefing fit pass must run and finish, and the panel clip guard
# must stay off, or text could tell the rects apart while still being
# hidden. A bad option, an out-of-range site, or a capture option
# (--out or --scene) also fails, so a pass always means this check ran.
# A headless run with any mode other than briefing fails: it cannot draw
# a picture or a live site, so it must not silently verify the briefing
# instead and report a pass for a check that never ran.
#
# --all-sites checks every contract in the catalog at both sizes, one
# fresh briefing per contract. It is headless-only and takes no other
# option. tests/run_standard_tests.ps1 runs it as part of the
# standard test run. Windowed runs ignore it.
#

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Briefing := preload("res://scripts/ui/contract_briefing.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const CHECK_SIZES: Array[Vector2i] = [Vector2i(1170, 540), Vector2i(540, 1170)]

var _out := ""
var _mode := "briefing"
var _site := 28
var _site_given := false
var _scene := ""
var _save_path := ""
var _size_given := Vector2i.ZERO
var _parse_failed := ""
var _all_sites := false


func _initialize() -> void:
	_save_path = Save.fixture_path("capture")
	Save.override_path = _save_path
	for argument: String in OS.get_cmdline_user_args():
		if argument.trim_prefix("--") == "all-sites":
			_all_sites = true
			continue
		var parts := argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			_parse_failed = "bad argument '%s' (use --key=value)" % argument
			continue
		match parts[0]:
			"out": _out = parts[1]
			"mode":
				_mode = parts[1]
				if _mode != "briefing" and _mode != "game":
					_parse_failed = "--mode=%s is not briefing or game" % _mode
			"site":
				if parts[1].is_valid_int():
					_site = int(parts[1])
					_site_given = true
				else:
					_parse_failed = "--site=%s is not a number" % parts[1]
			"scene": _scene = parts[1]
			"size":
				var extent := parts[1].split("x")
				if extent.size() == 2 and extent[0].is_valid_int() and extent[1].is_valid_int() \
						and int(extent[0]) > 0 and int(extent[1]) > 0:
					_size_given = Vector2i(int(extent[0]), int(extent[1]))
					DisplayServer.window_set_size(_size_given)
				else:
					_parse_failed = "--size=%s is not WIDTHxHEIGHT" % parts[1]
			_:
				_parse_failed = "unknown option --%s" % parts[0]
	_run.call_deferred()


func _run() -> void:
	var bad_all_sites := _all_sites and (not _out.is_empty() or not _scene.is_empty()
			or _size_given != Vector2i.ZERO or _site_given or _mode != "briefing")
	if bad_all_sites:
		print("FAIL framing_capture: --all-sites takes no other option")
		Save.remove_files(_save_path)
		quit(1)
		return
	if _parse_failed != "" or _site < 0 or _site >= Catalog.SPECS.size():
		print("FAIL framing_capture: ", _parse_failed if _parse_failed != "" \
			else "--site=%d is out of range 0-%d" % [_site, Catalog.SPECS.size() - 1])
		Save.remove_files(_save_path)
		quit(1)
		return
	# Elif chain: exactly one branch runs, so each path is plain to read.
	if DisplayServer.get_name() == "headless":
		if _all_sites:
			var all_ok := await _verify_all()
			Save.remove_files(_save_path)
			quit(0 if all_ok else 1)
			return
		# The single-site check below runs when _all_sites is false.
		# (An earlier bug hid this path: a print after the all-sites
		# branch never ran, so the check hung. Keep the branches apart
		# with elif so each path is plain to read.)
		elif not _out.is_empty() or not _scene.is_empty():
			print("FAIL framing_capture headless: --out and --scene need a window; headless draws no picture. Run windowed for a capture, or drop them for the layout check.")
			Save.remove_files(_save_path)
			quit(1)
			return
		elif _mode != "briefing":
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
	var save_error := image.save_png(_out)
	print("CAPTURED ", image.get_size(), " → ", _out, " exit ", save_error)
	if save_error == OK:
		print("TEST PASS framing_capture_windowed size=%s" % str(image.get_size()))
	else:
		print("TEST FAIL framing_capture_windowed size=%s" % str(image.get_size()))
	Save.remove_files(_save_path)
	quit(0 if save_error == OK else 1)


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
	var sizes: Array[Vector2i] = [_size_given] if _size_given != Vector2i.ZERO else CHECK_SIZES
	var ok := await _briefing_failures(_site, sizes)
	if ok == 0:
		print("BRIEFING LAYOUT PASS site=", _site, " id=", Catalog.SPECS[_site].id, " sizes=", sizes)
		print("TEST PASS framing_capture checks=%d failures=0" % sizes.size())
		return true
	print("BRIEFING LAYOUT FAILURES: ", ok)
	print("TEST FAIL framing_capture checks=%d failures=%d" % [sizes.size(), ok])
	return false

# Checks one contract at the listed sizes. The briefing fit pass must
# have run and finished, the clip guard must be off, and every control
# must have a size and no overlap. Returns the problem count.
func _briefing_failures(site: int, sizes: Array[Vector2i]) -> int:
	root.size = sizes[0]
	await process_frame
	var briefing := Briefing.new()
	root.add_child(briefing)
	briefing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	briefing.present(Catalog.SPECS[site], "Potential earnings   64–220 coins", false)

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
	if briefing.get("_objective_labels").size() != 3 or briefing.get("_objective_stars").size() != 3:
		print("  FAIL site=", site, " id=", Catalog.SPECS[site].id,
			" briefing has ", briefing.get("_objective_labels").size(),
			" objective rows and ", briefing.get("_objective_stars").size(),
			" stars, expected 3 each; the check would be incomplete")
		root.remove_child(briefing)
		briefing.free()
		return 1
	for size: Vector2i in sizes:
		root.size = size
		await process_frame
		briefing.layout(Rect2(Vector2.ZERO, Vector2(size)), size.y > size.x)
		# The briefing fits itself in a deferred pass. Wait for that pass
		# to run and finish, so rects are read after layout, not before.
		var fitting_seen := false
		for index in range(30):
			await process_frame
			fitting_seen = fitting_seen or bool(briefing.get("_fitting"))
			if fitting_seen and not bool(briefing.get("_fitting")):
				break
		await process_frame
		var problems: Array[String] = []

		if not fitting_seen:
			problems.append("briefing fit pass never ran; rects are not reliable")
		if bool(briefing.get("_fitting")):
			problems.append("briefing fit pass did not finish; rects are not reliable")
		if details.clip_contents:
			problems.append("details panel clips its contents (text does not fit)")

		# A missing or zero-size control cannot overlap anything, so it
		# must fail here instead of passing the pair loop below unseen.
		var rects := {}
		for name: String in names:
			var control := controls[name] as Control
			if control == null:
				problems.append("%s is missing" % name)
				continue
			var rect := control.get_global_rect()
			if rect.size.x <= 0.0 or rect.size.y <= 0.0:
				problems.append("%s has no size (%s)" % [name, rect])
				continue
			rects[name] = rect

		# The check: no two controls may overlap.
		var rect_names := rects.keys()
		for a: int in range(rect_names.size()):
			for b: int in range(a + 1, rect_names.size()):
				var shared: Rect2 = rects[rect_names[a]].intersection(rects[rect_names[b]])
				if shared.size.x > 1.0 and shared.size.y > 1.0:
					problems.append("%s overlaps %s (%s)" % [rect_names[a], rect_names[b], shared])

		for problem: String in problems:
			print("  FAIL site=", site, " id=", Catalog.SPECS[site].id, " ", size, " ", problem)
		if problems.is_empty():
			print("  PASS site=", site, " id=", Catalog.SPECS[site].id, " ", size, " tier=", briefing.get("_tier"))
		failures += problems.size()

	root.remove_child(briefing)
	briefing.free()
	return failures


# Checks every contract in the catalog at both sizes with a fresh
# briefing per contract, so one contract cannot carry state into the next.
func _verify_all() -> bool:
	var failures := 0
	var clean := 0
	for site in range(Catalog.SPECS.size()):
		var site_failures := await _briefing_failures(site, CHECK_SIZES)
		failures += site_failures
		if site_failures == 0:
			clean += 1
	print("BRIEFING LAYOUT ALL-SITES ", "PASS" if failures == 0 else "FAIL", " sites=", clean, "/", Catalog.SPECS.size(), " failures=", failures)
	if failures == 0:
		print("TEST PASS framing_capture checks=%d failures=0 sites=%d/%d" % [Catalog.SPECS.size() * CHECK_SIZES.size(), clean, Catalog.SPECS.size()])
	else:
		print("TEST FAIL framing_capture checks=%d failures=%d sites=%d/%d" % [Catalog.SPECS.size() * CHECK_SIZES.size(), failures, clean, Catalog.SPECS.size()])
	return failures == 0
