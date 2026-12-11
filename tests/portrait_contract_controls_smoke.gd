extends SceneTree

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")

var _failures := 0
var _checks := 0
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("portrait")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	var landscape := "--landscape" in OS.get_cmdline_user_args()
	var contracts := [9, 10, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27]
	if "--office" in OS.get_cmdline_user_args():
		contracts = [16, 17, 18]
	elif "--commercial" in OS.get_cmdline_user_args():
		contracts = Catalog.ORDER.slice(13, 22)
	elif "--commercial-finale" in OS.get_cmdline_user_args():
		contracts = Catalog.ORDER.slice(19, 22)
	elif "--industrial" in OS.get_cmdline_user_args():
		contracts = Catalog.ORDER.slice(22)
	elif "--industrial-late" in OS.get_cmdline_user_args():
		contracts = Catalog.ORDER.slice(25)
	elif "--finale" in OS.get_cmdline_user_args():
		contracts = Catalog.ORDER.slice(28)
	for index in contracts:
		var spec := Catalog.SPECS[index]
		paused = false
		change_scene_to_file(spec.scene_path)
		await scene_changed
		var site = current_scene
		var input := TouchControls.new()
		root.add_child(input)
		input.layout(Rect2(117, 27, 2187, 1026) if landscape else Rect2(36, 108, 1008, 2205))
		input.swung.connect(site.crane.swipe_swing)
		input.lifted.connect(site.crane.swipe_height)
		input.driven.connect(func(value: Vector2) -> void: site.crane.touch_drive = value)
		await _ticks(36)
		var swing := Vector2(1460, 670) if landscape else Vector2(728, 2080)
		var end := swing + Vector2(27, 170)
		var hoist := Vector2(2240, 930) if landscape else Vector2(968, 2170)
		if spec.id in ["glass_annex", "workshop_strip"]:
			_pull(input, hoist, hoist + Vector2(0, -110))
			await _ticks(52)
		_pull(input, swing, end)
		var reposition := spec.id in ["brick_duplex", "corner_row", "courtyard_house", "warehouse_row",
			"concrete_office", "three_swings", "narrow_service_lane", "split_level_store", "machinery_annex",
			"twin_towers", "clear_access", "final_shift", "kings_contract"]
		if reposition:
			await _ticks(75)
			_check(site.wall.direct_hits.size() == 1, spec.title + " releases its first support")
			await _drive(input, -98, 72)
			var travel: Vector3 = site.crane.travel_offset()
			_check(travel.x < -1.0 and absf(travel.z) < 0.35, spec.title + " repositions on the site axis")
			if spec.id in ["split_level_store", "machinery_annex", "final_shift"]:
				_pull(input, hoist, hoist + Vector2(0, -110))
				await _ticks(54)
			else:
				await _ticks(16)
			_pull(input, swing, end)
		if spec.id == "three_swings":
			await _ticks(75)
			_check(site.wall.direct_hits.size() == 2, "Three Swings releases its middle and west frames")
			await _drive(input, 98, 108)
			await _ticks(16)
			_pull(input, swing, end)
		await create_timer(12.0 if spec.id == "kings_contract" else
			10.0 if spec.id in ["narrow_service_lane", "sorting_yard", "twin_towers", "clear_access", "final_shift"] else 6.0).timeout
		_check(site._attempt.state == Attempt.State.RESULTS and site._attempt.stars == 3 and site._result_saved,
			spec.title + " settles with three stars from the authored route")
		if spec.id == "three_swings":
			_check(site._attempt.swings == 3 and not site.wall.protected_damage,
				"Three Swings uses all three releases and preserves the motor")
		print(spec.title, " | ", site.wall.direct_hits, " | ", site.crane.travel_offset(), " | ", site._attempt.stars,
			" stars in ", site._attempt.swings, " swings | ", site.wall.detached_count, "/", site.wall.piece_count(), " pieces | chain ", site.wall.peak_cascade,
			" | recovered ", site.wall.recovered, " | cleared ", site.wall.clearance_ready)
		if spec.clearance_zone.has_area() and not site.wall.clearance_ready:
			for body in site.wall.get_children():
				if body is RigidBody3D:
					print(body.name, " | ", body.position, " | frozen ", body.freeze, " | in lane ", site.wall._blocks_clearance(body))
		if not spec.salvage_piece.is_empty() and not site.wall.recovered:
			var crate := site.wall.get_node_or_null(NodePath(spec.salvage_piece)) as RigidBody3D
			if crate:
				print(crate.name, " | ", crate.position, " | speed ", crate.linear_velocity.length())
		input.queue_free()
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout
	Save.remove_files(_save_path)
	if _failures == 0:
		print("TEST PASS portrait_contract_controls_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL portrait_contract_controls_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _pull(input: TouchControls, origin: Vector2, end: Vector2) -> void:
	input.touch(0, origin, true, false, false, 1000)
	input.drag(0, end)
	input.touch(0, end, false, false, false, 1100)


func _drive(input: TouchControls, displacement: float, count: int) -> void:
	var stick := input.drive_area.get_center()
	var end := stick + Vector2(displacement, 0)
	input.touch(0, stick, true, false, false, 2500)
	input.drag(0, end)
	await _ticks(count)
	input.touch(0, end, false, false, false, 3700)


func _ticks(count: int) -> void:
	for index in range(count):
		await physics_frame


func _check(ok: bool, description: String) -> void:
	_checks += 1
	if ok:
		print("PASS ", description)
	else:
		push_error(description)
		_failures += 1
