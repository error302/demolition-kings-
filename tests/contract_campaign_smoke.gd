extends SceneTree

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Results := preload("res://scripts/gameplay/contract_save.gd")
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for index in Catalog.ORDER:
		var spec := Catalog.SPECS[index]
		paused = false
		change_scene_to_file(spec.scene_path)
		await scene_changed
		var site = current_scene
		await _wait_ticks(32)
		site.crane.hoist_rate = 1.2
		site.crane.swipe_swing(1.0, 0.065)
		await _wait_ticks(78)
		if index == 1:
			if site.wall.detached_count != 1:
				failed += 1
			site.crane.swipe_drive(Vector2(-0.98, 0))
			await _wait_ticks(87)
			site.crane.swipe_swing(1.0, 0.065)
		await create_timer(6.0).timeout
		var attempt = site._attempt
		print(spec.title, ": ", site.wall.detached_count, "/", site.wall.piece_count(),
			" | ", attempt.progress, "% | ", attempt.swings, " swings | ", attempt.stars, " stars | hits ",
			site.wall.direct_hits, " | chain ", site.wall.peak_cascade, " | protected ", not site.wall.protected_damage)
		if attempt.state != Attempt.State.RESULTS or attempt.stars != 3 or not site._result_saved:
			push_error("Three-star baseline solution failed: " + spec.title)
			failed += 1
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout
	quit(0 if failed == 0 else 1)


func _wait_ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
