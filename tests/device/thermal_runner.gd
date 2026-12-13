# Shared by the desktop test and the isolated Android profiling export.
extends Control

const Pref := preload("res://scripts/ui/reward_preferences.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
var started := 0
var cycles := 0
var deadline := 0
var mode := 0
var interrupted := false
var desktop_cycles := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if desktop_cycles and not OS.has_feature("mobile") and OS.is_debug_build():
		start_run()
		return
	if not OS.is_debug_build() or not FileAccess.file_exists("user://profile.txt"):
		get_tree().quit()
		return
	mode = int(FileAccess.get_file_as_string("user://profile.txt"))
	DirAccess.remove_absolute("user://profile.txt")
	start_run()


func start_run() -> void:
	if mode not in [1,2]:
		get_tree().quit(1)
		return
	Save.override_path = Save.fixture_path("thermal")
	Pref.override_path = Save.override_path + ".cfg"
	var prefs := Pref.new()
	prefs.quality = mode as Pref.Quality
	prefs.orientation = 1
	prefs.audio = false
	prefs.foundry_gold = false
	prefs.save_settings()
	DisplayServer.screen_set_keep_on(true)
	_run.call_deferred()


func _notification(what: int) -> void:
	if started and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		interrupted = true


func _process(_delta: float) -> void:
	if desktop_cycles or not started:
		return
	if interrupted or Time.get_ticks_msec() > deadline:
		print("SOAK_ABORT ", cycles)
		get_tree().quit(2)
	if FileAccess.file_exists("user://heartbeat"):
		DirAccess.remove_absolute("user://heartbeat")
		deadline = Time.get_ticks_msec() + 50000


func _run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	await tree.create_timer(1.0).timeout
	started = Time.get_ticks_msec()
	deadline = started + 50000
	print("SOAK_START ", mode)
	while (cycles < desktop_cycles if desktop_cycles else Time.get_ticks_msec() - started < 1200000):
		tree.paused = false
		tree.change_scene_to_file("res://scenes/contracts/stack_yard.tscn")
		await tree.scene_changed
		var site = tree.current_scene
		for tick in 32:
			await tree.physics_frame
			if desktop_cycles and tree.paused:
				print("DESKTOP_RESUME_BEFORE ", cycles + 1)
				site._set_paused(false)
		site.crane.swipe_swing(1.0, 0.065)
		var limit := Time.get_ticks_msec() + 14000
		while not site._result_saved and Time.get_ticks_msec() < limit:
			if desktop_cycles and tree.paused:
				print("DESKTOP_RESUME ", cycles + 1)
				site._set_paused(false)
			await tree.process_frame
		if not site._result_saved or site._attempt.stars != 3 or site.wall.detached_count != 37 or site.wall.debris.peak > 24 or site.wall.pending_count() or site.wall.debris.escaped:
			print("SOAK_FAILED ", cycles, " paused=", tree.paused, " saved=", site._result_saved, " stars=", site._attempt.stars, " detached=", site.wall.detached_count, " pending=", site.wall.pending_count(), " swings=", site._attempt.swings, " escaped=", site.wall.debris.escaped)
			tree.quit(1)
			return
		cycles += 1
		print("SOAK_CYCLE ", cycles, " ", Time.get_ticks_msec() - started)
		await tree.create_timer(1.35).timeout
	tree.paused = false
	tree.unload_current_scene()
	await tree.create_timer(0.4).timeout
	print("SOAK_COMPLETE ", cycles, " ", Time.get_ticks_msec() - started)
	Save.remove_files(Save.override_path)
	DirAccess.remove_absolute(Pref.override_path)
	tree.quit()
