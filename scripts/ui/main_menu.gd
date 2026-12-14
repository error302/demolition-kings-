extends Node3D

# Main menu. Ordinary startup lands here after the studio splash. The menu reads
# the same offline career save as the contracts and only offers implemented
# destinations.

const Foundry := preload("res://scripts/ui/components/foundry.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const World := preload("res://scripts/ui/menu_world.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Progress := preload("res://scripts/gameplay/career_progress.gd")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")
const DailyJob := preload("res://scripts/gameplay/daily_job.gd")
const GameButton := preload("res://scripts/ui/components/game_button.gd")
const CurrencyCounter := preload("res://scripts/ui/components/currency_counter.gd")
const BRAND := preload("res://assets/branding/logo-transparent.png")

const HUB := {
	"contracts": "res://scenes/contracts/hub_contracts.tscn",
	"career": "res://scenes/contracts/hub_career.tscn",
	"store": "res://scenes/contracts/hub_store.tscn",
	"garage": "res://scenes/contracts/hub_garage.tscn",
	"trophies": "res://scenes/contracts/hub_trophies.tscn",
	"settings": "res://scenes/contracts/hub_settings.tscn",
	"briefing": "res://scenes/contracts/dispatch_briefing.tscn",
}

var _save := Save.new()
var _preferences := Preferences.new()
var _world: Node3D
var _overlay: Control
var _shade := TextureRect.new()
var _wash := GradientTexture2D.new()
var _dispatch: Label
var _xp: Label
var _track := ProgressBar.new()
var _stack: VBoxContainer
var _rank_strip := PanelContainer.new()
var _featured := PanelContainer.new()
var _extras := HBoxContainer.new()
var _destinations := GridContainer.new()
var _logo: TextureRect
var _rank: Label
var _counters: PanelContainer
var _coins_counter: Control
var _xp_counter: Control
var _hero_logo: TextureRect
var _next_title: Label
var _next_detail: Label
var _switch: Button
var _primary: Button
var _daily_button: Button
var _free_button: Button
var _fade: ColorRect
var _opened := false
var _busy := false
var _portrait := false
var _safe := Rect2()
var _last_size := Vector2.ZERO
var _sounds: SoundLibrary


func _ready() -> void:
	Save.sandbox = false
	_preferences.load_settings()
	_save.open()
	_preferences.apply_graphics(get_viewport())
	_world = World.new()
	_world.low = _preferences.low
	_world.coastal = _preferences.coastal and _save.tier("coast") > 0
	_world.reduced = _preferences.reduced
	add_child(_world)
	_sounds = SoundLibrary.new()
	add_child(_sounds)
	_sounds.play_loop("music", "lib_loop_music_menu.wav", &"Music", -16.0)
	_build_ui()
	_stack.minimum_size_changed.connect(_fit_stack, CONNECT_DEFERRED)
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
	_wash.gradient = Gradient.new()
	_wash.gradient.offsets = PackedFloat32Array([0.0, 0.58, 0.76, 1.0])
	# Lighter than before above the sheet: the crane is the hero and should
	# not sit under an almost opaque wash.
	_wash.gradient.colors = PackedColorArray([Color("#081a34c9"), Color("#0e284559"), Color("#123d5b00"), Color("#123d5b00")])
	_shade.texture = _wash
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_shade)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 18)
	_overlay.add_child(_stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 28)
	_stack.add_child(_rank_strip)
	_rank_strip.add_child(header)
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color("#111f32ef")
	strip.border_color = Color("#ffd458")
	strip.set_border_width_all(3)
	strip.set_corner_radius_all(22)
	strip.set_content_margin_all(12)
	strip.content_margin_right = 24
	_rank_strip.add_theme_stylebox_override("panel", strip)
	var plate := PanelContainer.new()
	var enamel := StyleBoxFlat.new()
	enamel.bg_color = Color(0, 0, 0, 0)
	enamel.border_color = Color("#ffd43b")
	enamel.set_border_width_all(3)
	enamel.set_corner_radius_all(100)
	enamel.set_content_margin_all(4)
	plate.add_theme_stylebox_override("panel", enamel)
	header.add_child(plate)
	_logo = TextureRect.new()
	_logo.texture = BRAND
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(96, 96)
	plate.add_child(_logo)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 3)
	header.add_child(identity)
	_rank = _profile_label(identity, HORIZONTAL_ALIGNMENT_LEFT)
	_rank.theme_type_variation = &"Display"
	_rank.add_theme_font_size_override("font_size", 44)
	_track.show_percentage = false
	_track.custom_minimum_size.y = 10
	identity.add_child(_track)
	_xp = _profile_label(header, HORIZONTAL_ALIGNMENT_RIGHT)
	_xp.size_flags_horizontal = Control.SIZE_SHRINK_END
	_xp.custom_minimum_size.x = 166
	_counters = PanelContainer.new()
	var counter_style := StyleBoxFlat.new()
	counter_style.bg_color = Color("#202b38d9")
	counter_style.border_color = Color("#ffd43b")
	counter_style.set_border_width_all(2)
	counter_style.set_corner_radius_all(16)
	counter_style.content_margin_left = 18
	counter_style.content_margin_right = 22
	counter_style.content_margin_top = 12
	counter_style.content_margin_bottom = 12
	_counters.add_theme_stylebox_override("panel", counter_style)
	_counters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_counters)
	var counter_box := VBoxContainer.new()
	counter_box.add_theme_constant_override("separation", 10)
	counter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counters.add_child(counter_box)
	_coins_counter = CurrencyCounter.new()
	_coins_counter.reduced = _preferences.reduced
	counter_box.add_child(_coins_counter)
	_xp_counter = CurrencyCounter.new()
	_xp_counter.reduced = _preferences.reduced
	counter_box.add_child(_xp_counter)
	_hero_logo = TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = BRAND
	crop.region = Rect2(BRAND.get_size() * 0.125, BRAND.get_size() * 0.75)
	_hero_logo.texture = crop
	_hero_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hero_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_logo.custom_minimum_size = Vector2(232, 232)
	_hero_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_hero_logo)
	var featured := _featured
	var featured_style := StyleBoxFlat.new()
	featured_style.bg_color = Color("#202b38e6")
	featured_style.border_color = Color("#ffd43b")
	featured_style.set_border_width_all(2)
	featured_style.set_corner_radius_all(18)
	featured_style.shadow_color = Color("#00000059")
	featured_style.shadow_size = 8
	featured_style.shadow_offset = Vector2(0, 5)
	featured_style.content_margin_left = 26
	featured_style.content_margin_right = 26
	featured_style.content_margin_top = 16
	featured_style.content_margin_bottom = 16
	featured.add_theme_stylebox_override("panel", featured_style)
	_stack.add_child(featured)
	var featured_box := VBoxContainer.new()
	featured_box.add_theme_constant_override("separation", 4)
	featured.add_child(featured_box)
	_dispatch = _label("", 29, Color("#ffd43b"), featured_box)
	_dispatch.theme_type_variation = &"Title"
	_next_title = _label("", 68, Color("#fff5df"), featured_box)
	_next_title.theme_type_variation = &"Display"
	_next_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next_detail = _label("", 31, Color("#cad8df"), featured_box)
	_next_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_primary = _action(_stack, "Continue career", _open.bind("briefing"), true)
	_extras.add_theme_constant_override("separation", 14)
	_stack.add_child(_extras)
	_daily_button = _action(_extras, "Daily job", _open_daily)
	_daily_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_daily_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	_daily_button.add_theme_constant_override("icon_max_width", 110)
	_free_button = _action(_extras, "Free demolition", _open_free)
	_free_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_free_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	_free_button.add_theme_constant_override("icon_max_width", 62)
	_daily_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_daily_button.add_theme_font_size_override("font_size", 26)
	_daily_button.size_flags_stretch_ratio = 1.55
	_free_button.add_theme_font_size_override("font_size", 28)
	var destinations := _destinations
	destinations.columns = 3
	destinations.add_theme_constant_override("h_separation", 16)
	destinations.add_theme_constant_override("v_separation", 9)
	_stack.add_child(destinations)
	_action(destinations, "Contracts", _open.bind("contracts"))
	_action(destinations, "Garage", _open.bind("garage"))
	_action(destinations, "Store", _open.bind("store"))
	_action(destinations, "Career", _open.bind("career"))
	_action(destinations, "Trophy room", _open.bind("trophies"))
	_action(destinations, "Settings", _open.bind("settings"))
	_switch = _action(_overlay, "Back to my career" if Save.guest else "Play as guest", _switch_profile)
	_switch.size_flags_horizontal = Control.SIZE_SHRINK_END
	_switch.custom_minimum_size = Vector2(292, 106)
	_switch.add_theme_font_size_override("font_size", 28)
	_fade = ColorRect.new()
	_fade.color = Color("#0d171f")
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0


func _switch_profile() -> void:
	if _busy:
		return
	_busy = true
	Save.guest = not Save.guest
	if get_tree().reload_current_scene() != OK:
		Save.guest = not Save.guest
		_busy = false


func _label(title: String, size: int, tint: Color, parent: Control = null) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	(parent if parent != null else _stack).add_child(label)
	return label


func _profile_label(parent: Control, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 27)
	label.add_theme_color_override("font_color", Color("#f2efe6"))
	label.horizontal_alignment = alignment
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label


func _action(parent: Control, title: String, action: Callable, primary := false) -> Button:
	var button := GameButton.new()
	button.reduced = _preferences.reduced
	button.text = title
	var key := "play" if primary else title.get_slice(" ", 0).to_lower()
	if parent != _overlay:
		button.icon = load("res://assets/ui/menu/%s.svg" % key) if primary or key == "daily" else Foundry.icon(title)
		button.add_theme_constant_override("h_separation", 10)
		button.add_theme_constant_override("icon_max_width", 72)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if primary else HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if primary else VERTICAL_ALIGNMENT_TOP
		if not primary:
			button.custom_minimum_size.y = 118
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 120 if primary else 94)
	button.add_theme_font_size_override("font_size", 42 if primary else 32)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	elif parent != _overlay:
		button.theme_type_variation = &"GameButtonSecondary"
	Foundry.style(button, primary, parent == _destinations)
	parent.add_child(button)
	button.pressed.connect(action)
	if primary:
		button.grab_focus()
	return button


func _refresh() -> void:
	var profile := _save.career()
	_rank.text = ("Guest  /  " if Save.guest else "") + Progress.rank(int(profile.xp))
	_coins_counter.set_coins(_save.coins())
	var xp := int(profile.xp)
	_xp_counter.set_xp(xp)
	_xp.text = "%s XP" % _thousands(xp)
	_track.max_value = Progress.RANK_XP.back()
	for threshold: int in Progress.RANK_XP:
		if threshold > xp:
			_track.max_value = threshold
			break
		_track.min_value = threshold if threshold < Progress.RANK_XP.back() else 0
	_track.value = xp
	var next := _save.next_uncleared_site()
	_primary.text = "Start career" if int(profile.clears) == 0 else "Continue career"
	if next >= 0:
		var spec := Catalog.SPECS[next]
		_dispatch.text = "CONTRACT %02d   /   %s" % [Catalog.ORDER.find(next) + 1, spec.district.to_upper()]
		_next_title.text = spec.title
		_next_detail.text = "%s   ·   %d–%d coins" % [spec.category_name(), Rules.reward(1, 0), Rules.reward(3, 0)]
	else:
		_dispatch.text = "CAREER   /   ALL DISTRICTS"
		_next_title.text = "Campaign complete"
		_next_detail.text = "%d cleared   ·   %d perfect" % [Catalog.ORDER.size(), int(profile.perfect_sites)]
		_primary.text = "Replay contracts"
	if not _save.error.is_empty():
		_next_title.text = "Career unavailable"
		_next_detail.text = _save.error
	if _save.error.is_empty():
		_xp.text = _next_title.text
		_xp.custom_minimum_size.x = 326
		_xp.add_theme_color_override("font_color", Color("#ffd453"))
		_xp.add_theme_font_size_override("font_size", 29)
	var stars_total := 0
	for value: Variant in _save.best_all().values():
		stars_total += int(value)
	_world.set_yard(stars_total, int(profile.get("marks", 0)))
	var effective := DailyJob.effective_date(profile)
	var daily_pick := DailyJob.pick(effective, DailyJob.eligible_sites(_save.best_all()))
	_daily_button.visible = not daily_pick.is_empty()
	if not daily_pick.is_empty():
		var daily_spec := Catalog.SPECS[int(daily_pick.site)]
		var done := str(profile.get("daily", {}).get("last", "")) == effective
		_daily_button.text = "Today's Job — %s · %s%s" % [daily_spec.title,
			DailyJob.modifier_label(str(daily_pick.modifier)), "  ·  Done" if done else ""]
		_daily_button.icon = load("res://assets/ui/thumbnails/%s.jpg" % daily_spec.id)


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
	_switch.reset_size()
	_switch.position = Vector2(_safe.end.x - _switch.size.x - 36, _safe.position.y + 32)
	_counters.reset_size()
	_counters.position = _safe.position + Vector2(36, 32)
	var logo_size := 346.0 if portrait else 212.0
	_hero_logo.custom_minimum_size = Vector2.ONE * logo_size
	_hero_logo.size = _hero_logo.custom_minimum_size
	_hero_logo.position = Vector2(_safe.get_center().x - logo_size * 0.5 if portrait else _safe.position.x + 330, _safe.position.y - 4)
	if not portrait:
		_switch.position.x = _safe.position.x + 590
	_world.compose(_portrait)
	_stack.size.x = minf(_safe.size.x - 88, 986 if portrait else 858)
	_stack.add_theme_constant_override("separation", 16 if portrait else 12)
	_featured.visible = not _save.error.is_empty()
	_primary.custom_minimum_size.y = 152 if portrait else 128
	_primary.add_theme_font_size_override("font_size", 56 if portrait else 48)
	for action: Button in _destinations.get_children():
		action.custom_minimum_size.y = 185 if portrait else 152
		action.add_theme_constant_override("icon_max_width", 96 if portrait else 78)
		action.add_theme_font_size_override("font_size", 36 if portrait else 32)
	_wash.fill_from = Vector2(0, 1) if portrait else Vector2.ZERO
	_wash.fill_to = Vector2.ZERO if portrait else Vector2.RIGHT
	_fit_stack.call_deferred()


func _fit_stack() -> void:
	var height := _stack.get_combined_minimum_size().y
	var room := _safe.size.y - (560.0 if _portrait else 214.0)
	var fit := clampf(room / maxf(height, 1.0), 0.72, 1.0)
	_stack.scale = Vector2.ONE * fit
	_stack.size.y = height
	if _portrait:
		_stack.position = Vector2(_safe.get_center().x - _stack.size.x * fit * 0.5, _safe.end.y - height * fit - 40)
		_shade.position = Vector2(0, _stack.position.y - 105)
		_shade.size = Vector2(_last_size.x, _last_size.y - _shade.position.y)
	else:
		_stack.position = Vector2(_safe.position.x + 52, _safe.get_center().y - height * fit * 0.5 + 84)
		_shade.position = Vector2.ZERO
		_shade.size = Vector2(_stack.position.x + _stack.size.x + 330, _last_size.y)


func _open_free() -> void:
	if _busy:
		return
	Save.sandbox = true
	DailyJob.pending_site = -1
	_open("contracts")


func _open_daily() -> void:
	if _busy:
		return
	var profile := _save.career()
	var chosen := DailyJob.pick(DailyJob.effective_date(profile), DailyJob.eligible_sites(_save.best_all()))
	if chosen.is_empty():
		return
	DailyJob.pending_site = int(chosen.site)
	_open("briefing")


func _open(destination: String) -> void:
	if _busy:
		return
	if destination == "briefing" and _save.next_uncleared_site() < 0 and DailyJob.pending_site < 0:
		destination = "contracts"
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
