extends Control

# Startup sequence: studio mark first, then the animated main menu. The menu
# scene loads on a worker thread while the mark is on screen, so the switch is
# immediate and there is no frozen frame.

const MENU := "res://scenes/ui/main_menu.tscn"
const MARK := preload("res://assets/branding/logo-transparent.png")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const MINIMUM_HOLD_MS := 1500
const TIPS := [
	"Tip: strike the base — everything above depends on it.",
	"Tip: drive first, then swing. Position wins contracts.",
	"Tip: raise the ball with the rail to reach high supports.",
	"Tip: two fingers over the site move the camera, never the machine.",
	"Tip: clean hands earn the King's Mark — spare every marked prop.",
]

var _bar: ProgressBar
var _status: Label
var _tip: Label
var _retry: Button
var _mark: TextureRect
var _studio: Label
var _column: VBoxContainer
var _preferences := Preferences.new()
var _started := 0
var _loaded := false
var _switched := false
var _progress: Array = []


func _apply_safe_insets() -> void:
	if not is_instance_valid(_column):
		return
	var physical := Vector2(DisplayServer.window_get_size())
	_column.offset_left = 40
	_column.offset_right = -40
	_column.offset_top = 0
	_column.offset_bottom = 0
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x >= physical.x * 0.6 and safe.size.y >= physical.y * 0.6 and physical.x > 0.0 and physical.y > 0.0:
		var content := Vector2(get_window().content_scale_size)
		var unit := content / physical
		_column.offset_left = maxf(40.0, safe.position.x * unit.x)
		_column.offset_right = -maxf(40.0, (physical.x - safe.end.x) * unit.x)
		_column.offset_top = maxf(24.0, safe.position.y * unit.y)
		_column.offset_bottom = -maxf(24.0, (physical.y - safe.end.y) * unit.y)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var physical := Vector2(DisplayServer.window_get_size())
	get_window().content_scale_size = Vector2i(1080, 1600) if physical.y > physical.x else Vector2i(1920, 1080)
	_preferences.load_settings()
	var background := TextureRect.new()
	var sky := GradientTexture2D.new()
	sky.gradient = Gradient.new()
	sky.gradient.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	sky.gradient.colors = PackedColorArray([Color("#0668c3"), Color("#62d6ff"), Color("#fff1bd")])
	sky.fill_to = Vector2.DOWN
	background.texture = sky
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.draw.connect(func() -> void:
		var bounds := background.size
		background.draw_circle(bounds * Vector2(0.8,0.23), bounds.x*0.065, Color("#fff3ba"), true, -1, true)
		for side in [0.17, 0.67]:
			var cloud := bounds * Vector2(side, 0.17 if side < 0.5 else 0.29)
			var radius := minf(bounds.x,bounds.y) * 0.044
			for puff in [-1, 0, 1]:
				background.draw_circle(cloud + Vector2(puff*radius, absf(puff)*radius*.38),
					radius * (1.25 if puff==0 else 0.82), Color("#e8faff"), true, -1, true)
		for i in 10:
			var origin := Vector2(bounds.x * i/8.0, bounds.y*(1.06 + 0.045*sin(i*2.0)))
			background.draw_circle(origin, bounds.y*0.29, Color("#329795"), true, -1, true)
		var skyline := Color("#166386")
		var unit := minf(bounds.x, bounds.y) * 0.01
		for i in 16:
			var x := bounds.x * i/15.0
			var y := bounds.y*.85 - unit * (9 + i*7%13)
			if bounds.x > bounds.y and absf(x - bounds.x*0.5) < 360:
				continue
			background.draw_rect(Rect2(x, y, 6*unit, bounds.y-y), skyline)
			for floor_index in 3:
				for pane in 2:
					background.draw_rect(Rect2(x+(1+pane*2.4)*unit, y+(1+floor_index*2.2)*unit,
						1.4*unit, unit), Color("#ffda80") if i%4==1 else Color("#52b0c4"))
		var pivot := Vector2(bounds.x*.17, bounds.y*.79 - 21*unit)
		background.draw_line(pivot, pivot+Vector2.DOWN*32*unit, skyline, unit*1.7)
		background.draw_line(pivot-Vector2.RIGHT*8*unit, pivot+Vector2.RIGHT*22*unit, skyline, unit*1.7)
		background.draw_polyline(PackedVector2Array([pivot+Vector2(-7,0)*unit, pivot+Vector2(0,-5)*unit,
			pivot+Vector2(19,0)*unit, pivot+Vector2(19,9)*unit]), skyline, unit*.52, true)
		background.draw_circle(pivot+Vector2(19,10)*unit, unit*1.7, skyline)
		for i in 12:
			var origin := Vector2(bounds.x * i/10.0, bounds.y*(1.08 + 0.052*cos(i*1.7)))
			background.draw_circle(origin, bounds.y*0.23, Color("#69be4b"), true, -1, true))
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 40
	column.offset_right = -40
	_column = column
	_apply_safe_insets()
	get_viewport().size_changed.connect(_apply_safe_insets)
	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(392, 392)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rim := StyleBoxFlat.new()
	rim.bg_color = Color.WHITE
	rim.border_color = Color("#ffbe0e")
	rim.set_border_width_all(12)
	rim.set_corner_radius_all(196)
	rim.corner_detail = 24
	rim.shadow_color = Color("#10487288")
	rim.shadow_offset = Vector2(0, 12)
	rim.shadow_size = 8
	seal.add_theme_stylebox_override("panel", rim)
	column.add_child(seal)
	_mark = TextureRect.new()
	_mark.texture = MARK
	var mask := ShaderMaterial.new()
	mask.shader = Shader.new()
	mask.shader.code = """shader_type canvas_item;
	varying vec4 tint;
	void vertex() { tint = COLOR; }
	void fragment() {
		vec2 pos = UV - vec2(0.5);
		vec4 logo = texture(TEXTURE, pos * 0.83 + vec2(0.5));
		COLOR = tint * vec4(logo.rgb, logo.a * (1.0 - smoothstep(0.485, 0.495, length(pos))));
	}"""
	_mark.material = mask
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mark.custom_minimum_size = Vector2(0, 346)
	seal.add_child(_mark)
	_studio = Label.new()
	_studio.text = "ERROR302 STUDIOS"
	_studio.theme_type_variation = &"Display"
	_studio.add_theme_font_size_override("font_size", 62)
	_studio.add_theme_color_override("font_color", Color("#103653"))
	_studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_studio)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 26
	column.add_child(spacer)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(minf(580.0, get_viewport_rect().size.x - 120.0), 22)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.value = 0.0
	column.add_child(_bar)
	_status = Label.new()
	_status.text = "Warming up the yard"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 31)
	_status.add_theme_color_override("font_color", Color("#123555"))
	_status.add_theme_color_override("font_outline_color", Color("#a0e6f6"))
	_status.add_theme_constant_override("outline_size", 5)
	column.add_child(_status)
	_tip = Label.new()
	_tip.text = TIPS[int(Time.get_ticks_msec() / 1000) % TIPS.size()]
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.add_theme_font_size_override("font_size", 26)
	_tip.add_theme_color_override("font_color", Color("#17507c"))
	_tip.add_theme_color_override("font_outline_color", Color("#a0e6f6"))
	_tip.add_theme_constant_override("outline_size", 4)
	column.add_child(_tip)
	_retry = Button.new()
	_retry.text = "Retry"
	_retry.custom_minimum_size = Vector2(260, 84)
	_retry.add_theme_font_size_override("font_size", 30)
	_retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry.hide()
	_retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	column.add_child(_retry)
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
			_bar.value = lerpf(_bar.value, 100.0 * float(_progress[0] if _progress.size() > 0 else 0.0), 0.4)
			_status.text = "Loading the yard"
		ResourceLoader.THREAD_LOAD_LOADED:
			if not _loaded:
				_loaded = true
				_bar.value = 100.0
				_status.text = "Ready"
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_status.text = "The menu could not be loaded"
			_retry.show()
			return
	if _loaded and Time.get_ticks_msec() - _started >= MINIMUM_HOLD_MS:
		_switched = true
		get_tree().change_scene_to_file(MENU)
