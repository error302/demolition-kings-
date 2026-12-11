extends SceneTree

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for index in [9, 10, 12]:
		var spec := Catalog.SPECS[index]
		paused = false
		change_scene_to_file(spec.scene_path)
		await scene_changed
		var site = current_scene
		var input := TouchControls.new()
		root.add_child(input)
		input.layout(Rect2(36, 108, 1008, 2205))
		input.swung.connect(site.crane.swipe_swing)
		input.driven.connect(func(value: Vector2) -> void: site.crane.touch_drive = value)
		await _ticks(36)
		var swing := Vector2(728, 2080)
		var end := Vector2(755, 2250)
		_pull(input, swing, end)
		await _ticks(75)
		_check(site.wall.direct_hits.size() == 1, spec.title + " releases its first support")
		var stick := Vector2(244, 2169)
		input.touch(0, stick, true, false, false, 2500)
		input.drag(0, stick + Vector2(-98, 0))
		await _ticks(72)
		input.touch(0, stick + Vector2(-98, 0), false, false, false, 3700)
		var travel: Vector3 = site.crane.travel_offset()
		_check(travel.x < -1.0 and absf(travel.z) < 0.35, spec.title + " repositions on the site axis")
		await _ticks(16)
		_pull(input, swing, end)
		await create_timer(6.0).timeout
		_check(site._attempt.state == Attempt.State.RESULTS and site._attempt.stars == 3 and site._result_saved,
			spec.title + " settles with three stars from two real actions")
		print(spec.title, " | ", site.wall.direct_hits, " | ", travel, " | ", site._attempt.stars, " stars")
		input.queue_free()
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout
	quit(0 if _failures == 0 else 1)


func _pull(input: TouchControls, origin: Vector2, end: Vector2) -> void:
	input.touch(0, origin, true, false, false, 1000)
	input.drag(0, end)
	input.touch(0, end, false, false, false, 1100)


func _ticks(count: int) -> void:
	for index in range(count):
		await physics_frame


func _check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ", description)
	else:
		push_error(description)
		_failures += 1
