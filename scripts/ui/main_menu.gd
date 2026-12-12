extends Node3D

# Main menu. Ordinary startup lands here after the studio splash. The menu reads
# the same offline career save as the contracts and only offers implemented
# destinations.

const World := preload("res://scripts/ui/menu_world.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Progress := preload("res://scripts/gameplay/career_progress.gd")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")
const BRAND := preload("res://assets/branding/demolition-king-logo.png")

const HUB := {
	"contracts": "res://scenes/contracts/hub_contracts.tscn",
	"garage": "res://scenes/contracts/hub_garage.tscn",
	"trophies": "res://scenes/contracts/hub_trophies.tscn",
	"settings": "res://scenes/contracts/hub_settings.tscn",
	"briefing": "res://scenes/contracts/dispatch_briefing.tscn",
}

var _save := Save.new()
var _preferences := Preferences.new()
var _world: Node3D
var _overlay: Control
var _panel: PanelContainer
var _stack: VBoxContainer
var _logo: TextureRect
var _rank: Label
var _wallet: Label
var _next_title: Label
var _next_detail: Label
var _primary: Button
var _fade: ColorRect
var _opened := false
var _busy := false
var _portrait := false
var _safe := Rect2()
var _last_size := Vector2.ZERO
var _sounds: SoundLibrary


func _ready() -> void:
	_preferences.load_settings()
	_world = World.new()
	_world.reduced = _preferences.reduced
	add_child(_world)
	_save.open()
	_preferences.load_settings()
	_sounds = SoundLibrary.new()
	add_child(_sounds)
	_sounds.play_loop("music", "lib_loop_music_menu.wav", &"Music", -16.0)
	_build_ui()
	_refresh()
	_layout()
	var viewport := get_viewport()
	viewport.size_changed.connect(_layout)
	var fade := create_tween()
	fade.tween_property(_overlay, "modulate:a", 1.0, 0.0 if _preferences.reduced else 0.35)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.modulate.a = 1.0
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101a23e8")
	style.border_color = Color("#eab83f")
	style.border_width_top = 4
	style.border_width_right = 1
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_right = 16
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	style.shadow_color = Color(0, 0, 0, 0.40)
	style.shadow_size = 18
	_panel.add_theme_stylebox_override("panel", style)
	_overlay.add_child(_panel)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 12)
	_panel.add_child(_stack)
	_logo = TextureRect.new()
	_logo.texture = BRAND
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(0, 118)
	_stack.add_child(_logo)
	var studio := _label("NURHELI SOLUTIONS", 20, Color("#a9b8c0"))
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	studio.add_theme_constant_override("outline_size", 0)
	var record := HBoxContainer.new()
	record.add_theme_constant_override("separation", 8)
	_stack.add_child(record)
	_rank = _chip(record, "")
	_wallet = _chip(record, "")
	_next_title = _label("", 27, Color("#eab83f"))
	_next_title.theme_type_variation = &"Title"
	_next_title.add_theme_font_size_override("font_size", 34)
	_next_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_next_title.clip_text = true
	_next_detail = _label("", 20, Color("#b9c6ce"))
	_next_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_next_detail.clip_text = true
	_primary = _action("Continue career", _open.bind("briefing"), true)
	_action("Contracts", _open.bind("contracts"))
	_action("Machinery garage", _open.bind("garage"))
	_action("Trophy room", _open.bind("trophies"))
	_action("Settings", _open.bind("settings"))
	_fade = ColorRect.new()
	_fade.color = Color("#0d171f")
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0


func _label(title: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	_stack.add_child(label)
	return label


func _chip(parent: Control, title: String) -> Label:
	var plate := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1c2a33")
	style.border_color = Color("#38505b")
	style.border_width_bottom = 2
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	plate.add_theme_stylebox_override("panel", style)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(plate)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 21)
	label.add_theme_color_override("font_color", Color("#f2efe6"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	plate.add_child(label)
	return label


func _action(title: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 74
	button.add_theme_font_size_override("font_size", 31)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	_stack.add_child(button)
	button.pressed.connect(func() -> void:
		_sounds.play_ui("ui_confirm", -8.0)
		action.call())
	if primary:
		button.grab_focus.call_deferred()
	return button


func _refresh() -> void:
	var profile := _save.career()
	_rank.text = Progress.rank(int(profile.xp))
	_wallet.text = "%s coins" % _thousands(_save.coins())
	var cleared := int(profile.clears) > 0
	_primary.text = "Continue career" if cleared else "Start career"
	var next := -1
	for index in Catalog.ORDER:
		if _save.best(Catalog.SPECS[index].id) == 0:
			next = index
			break
	if not cleared:
		_next_title.text = "Your first contract"
		_next_detail.text = "Learn the crawler crane and clear the practice wall."
	elif next >= 0:
		var spec := Catalog.SPECS[next]
		_next_title.text = spec.title
		_next_detail.text = "%s district  ·  %s  ·  potential %d–%d coins" % [
			spec.district, spec.category_name(), 100 + 20, 180 + 40]
	else:
		_next_title.text = "Campaign complete"
		_next_detail.text = "%d cleared  ·  %d perfect  ·  replay any job" % [
			int(profile.clears), int(profile.perfect_sites)]
	if not _save.error.is_empty():
		_next_title.text = "Career unavailable"
		_next_detail.text = _save.error


func _thousands(value: int) -> String:
	var text := str(value)
	var out := ""
	var count := 0
	for index in range(text.length() - 1, -1, -1):
		out = text[index] + out
		count += 1
		if count % 3 == 0 and index > 0:
			out = "," + out
	return out


func _layout() -> void:
	var physical := Vector2(DisplayServer.window_get_size())
	var portrait := physical.x > 0 and physical.y > physical.x
	var reference := Vector2i(1080, 1600) if portrait else Vector2i(1920, 1080)
	if get_window().content_scale_size != reference:
		get_window().content_scale_size = reference
	var fit := minf(physical.x / float(reference.x), physical.y / float(reference.y))
	var size := physical / maxf(fit, 0.01)
	if size == _last_size and portrait == _portrait:
		return
	_last_size = size
	_portrait = portrait
	var safe := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i()
	_safe = Rect2(Vector2.ZERO, size)
	if safe.has_area() and physical.x > 0 and physical.y > 0:
		var scale := size / physical
		var start := (Vector2(safe.position) * scale).clamp(Vector2.ZERO, size)
		var end := (Vector2(safe.end) * scale).clamp(Vector2.ZERO, size)
		if end.x - start.x > size.x * 0.6 and end.y - start.y > size.y * 0.6:
			_safe = Rect2(start, end - start)
	var margin := 22.0
	_world.compose(_portrait)
	if _portrait:
		_logo.custom_minimum_size = Vector2(0, 86)
		var width := minf(_safe.size.x - margin * 2.0, 760.0)
		var height := minf(_stack.get_combined_minimum_size().y + 44.0, _safe.size.y * 0.62)
		_panel.position = Vector2(_safe.position.x + (_safe.size.x - width) * 0.5,
			_safe.end.y - height - margin)
		_panel.size = Vector2(width, height)
		_panel.add_theme_stylebox_override("panel", _panel_style(true))
	else:
		_logo.custom_minimum_size = Vector2(0, 132)
		var width := 460.0
		var height := minf(_stack.get_combined_minimum_size().y + 48.0, _safe.size.y - margin * 2.0)
		_panel.position = Vector2(_safe.position.x + margin,
			_safe.position.y + (_safe.size.y - height) * 0.5)
		_panel.size = Vector2(width, height)
		_panel.add_theme_stylebox_override("panel", _panel_style(false))


func _panel_style(portrait: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101a23ea")
	style.border_color = Color("#eab83f")
	style.border_width_top = 4 if not portrait else 4
	style.border_width_right = 0 if portrait else 1
	style.border_width_bottom = 0 if portrait else 1
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 0 if portrait else 16
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	style.shadow_color = Color(0, 0, 0, 0.42)
	style.shadow_size = 18
	return style


func _open(destination: String) -> void:
	if _busy:
		return
	_busy = true
	_preferences.save_settings()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var target: String = HUB.get(destination, HUB["briefing"])
	var fade := create_tween()
	if _preferences.reduced:
		fade.tween_property(_fade, "modulate:a", 1.0, 0.0)
	else:
		fade.tween_property(_fade, "modulate:a", 1.0, 0.18)
	fade.tween_callback(func() -> void: get_tree().change_scene_to_file(target))
