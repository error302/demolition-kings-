extends Control

signal back
signal confirmed

const SitePreview := preload("res://scripts/ui/site_preview.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const STAR := preload("res://assets/awards/star-earned.png")
const GOLD := Color("#ffd183")

var _preview: SitePreview
var _header := VBoxContainer.new()
var _details := VBoxContainer.new()
var _top_gradient := TextureRect.new()
var _bottom_gradient := TextureRect.new()
var _details_bottom := 0.0


func present(spec: Spec, earned: String, replay: bool) -> void:
	_preview = SitePreview.new()
	add_child(_preview)
	_preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_preview.present(spec)
	_gradient(_top_gradient, Color("#0d171fdc"), Color("#0d171f00"))
	_gradient(_bottom_gradient, Color("#0d171f00"), Color("#0c161ff8"))
	add_child(_header)
	_header.add_theme_constant_override("separation", 7)
	_header.mouse_filter = MOUSE_FILTER_IGNORE
	var top := HBoxContainer.new()
	_header.add_child(top)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(copy)
	_text(copy, spec.district + "  /  " + spec.category_name(), 25, GOLD)
	_text(copy, spec.title, 53)
	var go_back := Button.new()
	go_back.text = "Contracts"
	go_back.custom_minimum_size = Vector2(192, 69)
	go_back.add_theme_font_size_override("font_size", 27)
	top.add_child(go_back)
	go_back.pressed.connect(func() -> void: back.emit())
	_text(_header, spec.machine + "   ·   Drag the site to inspect", 25, Color("#d0dce3"))
	add_child(_details)
	_details.add_theme_constant_override("separation", 13)
	_details.mouse_filter = MOUSE_FILTER_IGNORE
	for objective: String in [spec.primary, spec.efficiency, spec.mastery_label]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.mouse_filter = MOUSE_FILTER_IGNORE
		_details.add_child(line)
		var star := TextureRect.new()
		star.texture = STAR
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(36, 36)
		star.mouse_filter = MOUSE_FILTER_IGNORE
		line.add_child(star)
		_text(line, objective, 29)
	_text(_details, spec.tutorial, 23, Color("#bdcbd3"))
	_text(_details, earned, 26, GOLD)
	var start := Button.new()
	start.text = "Replay contract" if replay else "Begin contract"
	start.custom_minimum_size.y = 82
	start.add_theme_font_size_override("font_size", 30)
	start.add_theme_color_override("font_color", Color("#221c13"))
	start.add_theme_color_override("font_hover_color", Color("#221c13"))
	start.add_theme_color_override("font_focus_color", Color("#221c13"))
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("#ecc071")
	button_style.set_corner_radius_all(5)
	for state: String in ["normal", "hover", "pressed"]:
		start.add_theme_stylebox_override(state, button_style)
	_details.add_child(start)
	start.pressed.connect(func() -> void: confirmed.emit())
	_details.minimum_size_changed.connect(_position_details, CONNECT_DEFERRED)


func layout(safe: Rect2, portrait: bool) -> void:
	_preview.compose(portrait)
	_header.position = safe.position
	_header.size.x = safe.size.x
	var width := minf(safe.size.x, 1260.0) if portrait else minf(safe.size.x, 610.0)
	_details.size.x = width
	_details.position.x = safe.position.x if portrait else safe.end.x - width
	_details_bottom = safe.end.y
	_position_details()
	_top_gradient.position = Vector2.ZERO
	_top_gradient.size = Vector2(size.x, safe.position.y + 350.0)


func _position_details() -> void:
	_details.size.y = _details.get_combined_minimum_size().y
	_details.position.y = _details_bottom - _details.size.y
	_bottom_gradient.position.y = maxf(0.0, _details.position.y - 250.0)
	_bottom_gradient.size = Vector2(size.x, size.y - _bottom_gradient.position.y)


func _gradient(visual: TextureRect, top: Color, bottom: Color) -> void:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([top, bottom])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.width = 4
	texture.height = 256
	texture.fill_to = Vector2(0, 1)
	visual.texture = texture
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(visual)


func _text(parent: Control, value: String, points: int, tint := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
