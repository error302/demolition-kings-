extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
const DIR := "res://build/m7/swing/"
var phase := "after"


func _initialize() -> void:
	if "thumbnail" in OS.get_cmdline_user_args():
		thumbnail.call_deferred()
		return
	if "before" in OS.get_cmdline_user_args():
		phase = "before"
	elif "low" in OS.get_cmdline_user_args():
		phase = "low"
	Save.override_path = Save.fixture_path("art")
	Pref.override_path = Save.override_path + ".cfg"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	run.call_deferred()


func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	print(label, " ", picture.get_size(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var error := picture.save_png(DIR + phase + "-" + label + ".png")
	assert(error == OK)


func run() -> void:
	var prefs := Pref.new()
	prefs.quality = Pref.Quality.LOW if phase == "low" else Pref.Quality.MEDIUM
	prefs.reduced = true
	prefs.audio = false
	prefs.save_settings()
	change_scene_to_file("res://scenes/contracts/dispatch_briefing.tscn")
	await scene_changed
	await create_timer(1.1).timeout
	await snap("brief")
	current_scene._board._briefing_page.confirmed.emit()
	await scene_changed
	var site = current_scene
	for frame in 75:
		await physics_frame
	await snap("play")
	await create_timer(0.65).timeout
	site.crane.swipe_swing(1.0, 0.065)
	for frame in 250:
		await physics_frame
		if site.wall.detached_count >= 2:
			break
	for frame in 14:
		await physics_frame
	await snap("impact")
	await create_timer(3.5).timeout
	await snap("result")
	print("SCORE ", site._attempt.stars, " pieces ", site.wall.detached_count, " swings ", site._attempt.swings)
	var ok: bool = site._attempt.stars == 3 and site.wall.detached_count == 2 and site._attempt.swings == 1
	paused = false
	unload_current_scene()
	await create_timer(0.4).timeout
	Save.remove_files(Save.override_path)
	DirAccess.remove_absolute(Pref.override_path)
	quit(0 if ok else 1)


func thumbnail() -> void:
	var preview := preload("res://scripts/ui/site_preview.gd").new()
	root.add_child(preview)
	preview.size = Vector2(960, 540)
	preview.stretch_shrink = 1
	preview.present(preload("res://assets/contracts/first_swing.tres"))
	preview._view.msaa_3d = Viewport.MSAA_2X
	preview._site_distance = 8.4
	preview._elevation = 0.33
	preview._site_target = Vector3(0, 1.35, -1.32)
	await process_frame
	preview._frame()
	await RenderingServer.frame_post_draw
	var image := preview._view.get_texture().get_image()
	quit(image.save_jpg("res://assets/ui/thumbnails/first_swing.jpg", 0.91))
