extends Control

# Compact coins/XP readout modelled on the reference pills: a drawn icon
# (gold coin pile, or a blue XP hexagon) plus a thousands-separated value.
# Display only -- mouse clicks pass straight through. Screens preload
# this script, then call set_coins()/set_xp(); when animate is true the value
# counts up unless reduced is set from the player's motion preferences.

const ICON_SIZE := 56.0
const LABEL_X := 64.0
const FONT_SIZE := 28
const COUNT_SECONDS := 0.45

const GOLD := Color("#FFD43B")
const AMBER := Color("#F59E0B")
const WARM_WHITE := Color("#FFF5DF")
const EXPERIENCE_BLUE := Color("#46A5FF")
const SKY_BLUE := Color("#54BDF5")
const MIDNIGHT := Color("#142334")

enum Kind { COINS, XP }

@export var reduced := false

var _kind: Kind = Kind.COINS
var _target_value := 0
var _display_value := 0
var _label: Label
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(200, ICON_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.text = "0"
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", WARM_WHITE)
	add_child(_label)
	resized.connect(_layout_label)
	_layout_label()


func _ready() -> void:
	_layout_label()


func set_coins(amount: int, animate := false) -> void:
	_kind = Kind.COINS
	_set_value(amount, animate)


func set_xp(amount: int, animate := false) -> void:
	_kind = Kind.XP
	_set_value(amount, animate)


func get_value() -> int:
	return _target_value


func is_xp_mode() -> bool:
	return _kind == Kind.XP


func _set_value(amount: int, animate := false) -> void:
	_target_value = maxi(amount, 0)
	queue_redraw()
	if animate and not reduced and is_inside_tree():
		_kill_tween()
		_tween = create_tween()
		_tween.tween_method(_apply_display_value, _display_value, _target_value, COUNT_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_kill_tween()
		_apply_display_value(_target_value)


func _apply_display_value(value: int) -> void:
	_display_value = value
	if _label != null:
		_label.text = _format(value)
		_fit_minimum()
		_layout_label()


func _format(value: int) -> String:
	var text := str(value)
	var out := ""
	var count := 0
	for index in range(text.length() - 1, -1, -1):
		out = text[index] + out
		count += 1
		if count % 3 == 0 and index > 0:
			out = "," + out
	return out


func _fit_minimum() -> void:
	var font := _label.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	if font != null:
		var width := font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
		custom_minimum_size = Vector2(LABEL_X + width + 12.0, ICON_SIZE)


func _layout_label() -> void:
	if _label == null:
		return
	var height := size.y if size.y > 0.0 else ICON_SIZE
	_label.position = Vector2(LABEL_X, 0)
	_label.size = Vector2(maxf(size.x - LABEL_X, 0.0), height)


func _draw() -> void:
	if _kind == Kind.XP:
		_draw_xp_hexagon()
	else:
		_draw_coin_pile()


func _icon_center() -> Vector2:
	var cy := size.y * 0.5 if size.y > 0.0 else ICON_SIZE * 0.5
	return Vector2(28.0, cy)


func _draw_coin_pile() -> void:
	var center := _icon_center()
	var radius := 13.0
	# Two coins on the ground, one stacked on top: the references' pile.
	for coin in [center + Vector2(-11, 10), center + Vector2(11, 10)]:
		_draw_coin(coin, radius)
	_draw_coin(center + Vector2(0, -9), radius)


func _draw_coin(at: Vector2, radius: float) -> void:
	draw_circle(at, radius, GOLD)
	draw_arc(at, radius, 0.0, TAU, 32, AMBER, 2.0, true)
	draw_arc(at, radius * 0.6, 0.0, TAU, 24, Color(AMBER, 0.55), 1.5, true)
	draw_circle(at + Vector2(-4, -5), 3.0, Color(WARM_WHITE, 0.9))


func _draw_xp_hexagon() -> void:
	var center := _icon_center()
	var points := PackedVector2Array()
	for i in range(6):
		var angle := -PI * 0.5 + float(i) * TAU / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * 24.0)
	draw_colored_polygon(points, EXPERIENCE_BLUE)
	var outline := PackedVector2Array(points)
	outline.append(points[0])
	draw_polyline(outline, MIDNIGHT, 2.5, true)
	var inner := PackedVector2Array()
	for point in points:
		inner.append(center + (point - center) * 0.66)
	draw_colored_polygon(inner, SKY_BLUE)
	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, center + Vector2(-24, 6), "XP",
			HORIZONTAL_ALIGNMENT_CENTER, 48.0, 17, WARM_WHITE)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
