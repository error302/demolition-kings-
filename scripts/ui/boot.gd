extends Control

# Startup sequence: studio mark first, then the animated main menu. The menu
# scene loads on a worker thread while the mark is on screen, so the switch is
# immediate and there is no frozen frame.

const MENU := "res://scenes/ui/main_menu.tscn"
const MARK := preload("res://assets/branding/launcher-safe.png")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const MINIMUM_HOLD_MS := 1500

var _bar: ProgressBar
var _status: Label
var _mark: TextureRect
var _studio: Label
var _preferences := Preferences.new()
var _started := 0
var _loaded := false
var _switched := false
var _progress: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var physical := Vector2(DisplayServer.window_get_size())
	get_window().content_scale_size = Vector2i(1080, 1600) if physical.y > physical.x else Vector2i(1920, 1080)
	_preferences.load_settings()
	var background := ColorRect.new()
	background.color = Color("#0d171f")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 40
	column.offset_right = -40
	_mark = TextureRect.new()
	_mark.texture = MARK
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mark.custom_minimum_size = Vector2(0, 168)
	column.add_child(_mark)
	_studio = Label.new()
	_studio.text = "NURHELI SOLUTIONS"
	_studio.theme_type_variation = &"Display"
	_studio.add_theme_font_size_override("font_size", 62)
	_studio.add_theme_color_override("font_color", Color("#eab83f"))
	_studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_studio)
	var sub := Label.new()
	sub.text = "GAME STUDIO"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color("#a9b8c0"))
	column.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 26
	column.add_child(spacer)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(minf(420.0, get_viewport_rect().size.x - 120.0), 8)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.value = 6.0
	column.add_child(_bar)
	_status = Label.new()
	_status.text = "Warming up the yard"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 21)
	_status.add_theme_color_override("font_color", Color("#8fa0aa"))
	column.add_child(_status)
	_started = Time.get_ticks_msec()
	ResourceLoader.load_threaded_request(MENU, "PackedScene")
	column.modulate.a = 1.0 if _preferences.reduced else 0.0
	if not _preferences.reduced:
		var fade := create_tween()
		fade.tween_property(column, "modulate:a", 1.0, 0.45)


func _process(_delta: float) -> void:
	if _switched:
		return
	var status := ResourceLoader.load_threaded_get_status(MENU, _progress)
	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_bar.value = lerpf(_bar.value, 12.0 + 78.0 * float(_progress[0] if _progress.size() > 0 else 0.0), 0.4)
			_status.text = "Loading the yard"
		ResourceLoader.THREAD_LOAD_LOADED:
			if not _loaded:
				_loaded = true
				_bar.value = 100.0
				_status.text = "Ready"
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_status.text = "The menu could not be loaded"
			return
	if _loaded and Time.get_ticks_msec() - _started >= MINIMUM_HOLD_MS:
		_switched = true
		get_tree().change_scene_to_file(MENU)
