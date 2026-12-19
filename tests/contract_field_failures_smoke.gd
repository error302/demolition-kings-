extends SceneTree

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
var failures := 0
var _checks := 0
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("field")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file(Catalog.SPECS[5].scene_path)
	await scene_changed
	var site = current_scene
	var original: int = site._career.coins()
	site._set_paused(true)
	await create_timer(3.0).timeout
	_check(site._attempt.elapsed == 0.0, "Pause does not consume the deadline")
	site._set_paused(false)
	await create_timer(26.0).timeout
	_check(site._attempt.outcome == Attempt.Outcome.LIMIT and site._career.coins() == original,
		"The authored deadline ends the attempt without awarding coins")
	paused = false
	change_scene_to_file(Catalog.SPECS[6].scene_path)
	await scene_changed
	site = current_scene
	original = site._career.coins()
	site.crane.swipe_height(-0.25)
	await create_timer(0.85).timeout
	site.crane.swipe_swing(1.0, 0.065)
	await create_timer(3.0).timeout
	_check(site.wall.salvage_damaged and site._attempt.outcome == Attempt.Outcome.SALVAGE_DAMAGED
		and site._career.coins() == original, "An actual high crane strike damages the crate and earns no reward")
	paused = false
	unload_current_scene()
	await process_frame
	Save.remove_files(_save_path)
	if failures == 0:
		print("TEST PASS contract_field_failures_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL contract_field_failures_smoke checks=%d failures=%d" % [_checks, failures])
	quit(1 if failures > 0 else 0)


func _check(value: bool, description: String) -> void:
	_checks += 1
	if value:
		print("PASS ", description)
	else:
		failures += 1
		push_error(description)
