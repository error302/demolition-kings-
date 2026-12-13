extends SceneTree

const Pref := preload("res://scripts/ui/reward_preferences.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	Save.override_path = Save.fixture_path("display")
	Pref.override_path = Save.override_path + ".cfg"
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)


func _run() -> void:
	check(Pref.use_low(0, 4294967296) and not Pref.use_low(0, 8589934592), "Auto memory threshold")
	check(not Pref.use_low(0, 0) and not Pref.use_low(2, 3000000000), "Unknown RAM and manual override")
	var pref := Pref.new()
	pref.left_handed = true
	pref.bulldozer = true
	pref.save_settings()
	for mode in [Pref.Quality.LOW, Pref.Quality.MEDIUM]:
		paused = false
		change_scene_to_file("res://scenes/contracts/hub_settings.tscn")
		await scene_changed
		var board = current_scene._board
		var pickers = board.find_children("*", "OptionButton", true, false)
		pickers[0].item_selected.emit(mode)
		pickers[1].item_selected.emit(mode)
		var low: bool = mode == Pref.Quality.LOW
		for toggle in board.find_children("*", "CheckButton", true, false):
			if toggle.text.begins_with("Larger objectives"):
				toggle.button_pressed = low
		var saved := Pref.new()
		saved.load_settings()
		check(saved.quality == mode and saved.frame_limit == mode and saved.large_hud == low, "Display choices persist")
		check(saved.bulldozer and saved.left_handed, "Other choices preserved")
		paused = false
		change_scene_to_file("res://scenes/contracts/stack_yard.tscn")
		await scene_changed
		var site = current_scene
		check(site.get_node("Sun").shadow_enabled != low, "Sun shadows follow quality")
		check(site._hint.get_theme_font_size("font_size") == (34 if low else 27), "Objective size")
		if DisplayServer.get_name() != "headless":
			check(Engine.max_fps == (30 if low else 60) and is_equal_approx(root.scaling_3d_scale, 0.75 if low else 1.0), "Rendering limits")
			check(site._effects._collapse.amount == (8 if low else 16), "Particle budget")
		site.crane.touch_drive = Vector2.LEFT
		site._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(paused and site.crane.touch_drive.is_zero_approx(), "Focus loss cancels drive and pauses")
		site._set_paused(false)
		for tick in 32:
			await physics_frame
		site.crane.swipe_swing(1.0, 0.065)
		await create_timer(7.0).timeout
		check(site.wall.detached_count == 37 and site.wall.pending_count() == 0 and site.wall.debris.peak <= 24,
			"Tower collapse and body budget")
		check(site._attempt.stars == 3 and site._result_saved, "Same mastery and settlement")
	Save.remove_files(Save.override_path)
	DirAccess.remove_absolute(Pref.override_path)
	print("TEST %s display_smoke checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL",checks,failures])
	quit(1 if failures else 0)
