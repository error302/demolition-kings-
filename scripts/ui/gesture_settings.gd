extends PanelContainer

signal changed(control: float, camera: float)

const PATH := "user://gesture_settings.cfg"
var _path := preload("res://scripts/gameplay/contract_save.gd").profile_path(PATH)
var _config := ConfigFile.new()
var _control: HSlider
var _camera: HSlider
var _dirty := false


func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#17232ce8")
	box.set_corner_radius_all(14)
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 18
	box.content_margin_bottom = 18
	add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	add_child(column)
	_config.load(_path)
	_control = _slider(column, "Swipe sensitivity", "control")
	_camera = _slider(column, "Camera sensitivity", "camera")
	hide()


func values() -> Vector2:
	return Vector2(_control.value, _camera.value)


func set_values(control: float, camera: float) -> void:
	_control.value = control
	_camera.value = camera


func _slider(column: VBoxContainer, title: String, key: String) -> HSlider:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 29)
	column.add_child(label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(310.0, 56.0)
	slider.min_value = 0.6
	slider.max_value = 1.6
	slider.step = 0.1
	var saved: Variant = _config.get_value("gesture", key, 1.0)
	slider.value = clampf(float(saved), 0.6, 1.6) if (saved is float or saved is int) and is_finite(saved) else 1.0
	column.add_child(slider)
	label.text = "%s    %d%%" % [title, roundi(slider.value * 100)]
	slider.value_changed.connect(func(value: float) -> void:
		_dirty = true
		label.text = "%s    %d%%" % [title, roundi(value * 100)]
		changed.emit(_control.value, _camera.value))
	return slider


func save() -> void:
	if not _dirty:
		return
	_config.set_value("gesture", "control", _control.value)
	_config.set_value("gesture", "camera", _camera.value)
	_dirty = _config.save(_path) != OK
