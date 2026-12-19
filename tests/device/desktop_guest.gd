# Rendered playthrough with isolated saves. Use -- --mouse-play.
extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
const OUT := "res://build/m7/"


func _initialize() -> void:
	if not "--mouse-play" in OS.get_cmdline_user_args() or not OS.is_debug_build():
		quit(1)
		return
	Save.override_path = Save.fixture_path("guest")
	Pref.override_path = Save.override_path + ".cfg"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	run.call_deferred()


func snap(label: String) -> void:
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OUT + label + ".png") == OK)


func run() -> void:
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	await snap("owner8")
	current_scene._switch.pressed.emit()
	await scene_changed
	assert(Save.guest)
	await snap("guest8")
	root.size = Vector2i(460, 920)
	await snap("guestTall8")
	current_scene._primary.pressed.emit()
	await scene_changed
	await snap("brief8")
	current_scene._board._briefing_page.confirmed.emit()
	await scene_changed
	var site = current_scene
	assert(site._touch.mouse_play and site._touch._guiding)
	await snap("guide8")
	# Let synchronous PNG capture finish before timing the first impact.
	await create_timer(0.6).timeout
	var origin: Vector2 = site._touch.swing_area.get_center() + Vector2(0, 118)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = origin if down else origin + Vector2(27, -196)
		root.push_input(click, true)
		await process_frame
	await create_timer(6).timeout
	assert(site._result_saved and site._attempt.stars == 3 and site._career.coins() == 220)
	assert(not site._touch._guiding and not site._result.bonus.visible)
	await snap("award8")
	paused = false
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	assert(current_scene._save.coins() == 220)
	current_scene._switch.pressed.emit()
	await scene_changed
	assert(not Save.guest and current_scene._save.coins() == 0)
	unload_current_scene()
	await create_timer(0.4).timeout
	for suffix in ["", "-guest"]:
		Save.remove_files(Save.override_path + suffix)
		if FileAccess.file_exists(Pref.override_path + suffix):
			DirAccess.remove_absolute(Pref.override_path + suffix)
	print("DESKTOP GUEST PASS")
	quit()
