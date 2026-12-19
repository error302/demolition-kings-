extends Control

signal back
signal confirmed

const SitePreview := preload("res://scripts/ui/site_preview.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const GameButton := preload("res://scripts/ui/components/game_button.gd")
const STAR := preload("res://assets/awards/star-earned.png")
const GOLD := Color("#ffd43b")

var _preview: SitePreview
var _header := VBoxContainer.new()
var _details := VBoxContainer.new()
var _top_gradient := TextureRect.new()
var _bottom_gradient := TextureRect.new()
var _details_bottom := 0.0
var _district_label: Label
var _title_label: Label
var _machine_label: Label
var _back_button: Button
var _objective_labels: Array[Label] = []
var _objective_stars: Array[TextureRect] = []
var _tutorial_label: Label
var _record_label: Label
var _chips: HFlowContainer
var _earned_label: Label
var _mark_label: Label
var _daily_label: Label
var _earned_base := ""
var _daily_text := ""
var _start_button: Button
var _details_width := 610.0
var _tier := 0
var _fitting := false
var _safe_rect := Rect2()
var _portrait := true


func present(spec: Spec, earned: String, replay: bool, excavator := false, bulldozer := false, extra := 0, daily_text := "", record_text := "", reduced := false) -> void:
	_preview = SitePreview.new()
	add_child(_preview)
	_preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_preview.present(spec, bulldozer)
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
	_district_label = _text(copy, spec.district + "  /  " + spec.category_name(), 25, GOLD)
	_title_label = _text(copy, spec.title, 53)
	_title_label.theme_type_variation = &"Display"
	var go_back := GameButton.new()
	_back_button = go_back
	go_back.reduced = reduced
	go_back.text = "Contracts"
	go_back.theme_type_variation = &"GameButtonSecondary"
	go_back.custom_minimum_size = Vector2(192, 69)
	go_back.add_theme_font_size_override("font_size", 27)
	top.add_child(go_back)
	go_back.pressed.connect(func() -> void: back.emit())
	var machine := "Bulldozer" if bulldozer else ("Excavator" if excavator else spec.machine)
	_machine_label = _text(_header, machine + "   ·   Drag to inspect", 24, Color("#f2efe6"))
	add_child(_details)
	_details.add_theme_constant_override("separation", 13)
	_details.mouse_filter = MOUSE_FILTER_IGNORE
	var objectives: Array[String] = [preload("res://scripts/gameplay/workshop.gd").objective(spec.primary, spec.time_limit, extra), spec.efficiency, spec.mastery_label]
	if bulldozer:
		objectives = spec.dozer_objectives()
	for index in range(objectives.size()):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.mouse_filter = MOUSE_FILTER_IGNORE
		_details.add_child(line)
		var star := TextureRect.new()
		star.texture = STAR
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(36, 36)
		star.modulate = [GOLD, Color("#7fb7d9"), Color("#8fd8b0")][mini(index, 2)]
		star.mouse_filter = MOUSE_FILTER_IGNORE
		line.add_child(star)
		_objective_stars.append(star)
		var tint := Color("#f5d88c") if index == 2 else Color("#f2efe6")
		_objective_labels.append(_text(line, objectives[index], 27, tint))
	var instruction := spec.dozer_hint if bulldozer else spec.tutorial
	if excavator:
		instruction = "Swipe to extend the bucket. Adjust height with the rail. Each reach uses one swing."
		if spec.id == "loading_bay":
			instruction += " Hit the right support, then drive left."
	if OS.has_feature("pc") and "--mouse-play" in OS.get_cmdline_user_args():
		instruction = instruction.replace("Swipe", "Drag")
	_tutorial_label = _text(_details, instruction, 23, Color("#bdcbd3"))
	_restriction_chips(spec, extra)
	if not record_text.is_empty():
		_record_label = _text(_details, record_text, 22, Color("#8fd8b0"))
	_earned_base = earned
	_earned_label = _text(_details, earned, 26, GOLD)
	var mark_goal := "full clear" if spec.mark_percent >= 100 else "%d%% demolition" % spec.mark_percent
	_mark_label = _text(_details, "King's Mark — %s, nothing damaged, inside par" % mark_goal, 24, Color("#f5d88c"))
	_daily_text = daily_text
	if not daily_text.is_empty():
		_daily_label = _text(_details, daily_text, 24, Color("#65c993"))
	var start := GameButton.new()
	_start_button = start
	start.reduced = reduced
	start.text = "Replay contract" if replay else "Begin contract"
	start.custom_minimum_size.y = 82
	start.add_theme_font_size_override("font_size", 30)
	start.theme_type_variation = &"PrimaryButton"
	_details.add_child(start)
	start.pressed.connect(func() -> void: confirmed.emit())
	_details.minimum_size_changed.connect(_position_details, CONNECT_DEFERRED)


func layout(safe: Rect2, portrait: bool) -> void:
	_safe_rect = safe
	_portrait = portrait
	_preview.compose(portrait)
	_header.position = safe.position
	_header.size.x = safe.size.x
	if portrait:
		_details_width = minf(safe.size.x, 1260.0)
	else:
		# A wider panel in short landscape screens wraps text onto fewer lines,
		# which is what lets the whole briefing fit the available height.
		# Short landscape windows: use most of the width so text wraps
		# onto fewer lines. Taller landscape keeps the narrower panel.
		var share := 0.94 if safe.size.y <= 400.0 else (0.88 if safe.size.y < 480.0 else 0.64)
		var cap := 1200.0 if safe.size.y <= 400.0 else 900.0
		_details_width = minf(safe.size.x, clampf(safe.size.x * share, 480.0, cap)) if safe.size.x > 480.0 else safe.size.x
	_details.size.x = _details_width
	_details.position.x = safe.position.x if portrait else safe.end.x - _details_width
	_details_bottom = safe.end.y
	_tier = 3 if safe.size.y <= 400.0 else 0
	_apply_tier()
	_position_details.call_deferred()
	_top_gradient.position = Vector2.ZERO
	_top_gradient.size = Vector2(size.x, safe.position.y + 350.0)


func _position_details() -> void:
	if _fitting or _details_bottom <= 0.0 or not is_inside_tree():
		return
	_fitting = true
	_details.size.x = _details_width
	await get_tree().process_frame
	var header_bottom := _header.position.y + _header.get_combined_minimum_size().y
	var available := _details_bottom - header_bottom - 16.0
	if available < 120.0:
		available = maxf(120.0, _details_bottom * 0.45)
	while _tier < 4 and _details.get_combined_minimum_size().y > available:
		_tier += 1
		_apply_tier()
		_details.reset_size()
		_details.size.x = _details_width
		await get_tree().process_frame
		_details.size.x = _details_width
		await get_tree().process_frame
	var needed := _details.get_combined_minimum_size().y
	if needed > available and not _portrait and _safe_rect.size.x > _details_width + 40.0:
		# Smallest tier still does not fit: trade scene width for fewer
		# wrapped lines before resorting to clipped text.
		_details_width = minf(_safe_rect.size.x - 16.0, _details_width * 1.35 + 80.0)
		_details.size.x = _details_width
		_details.position.x = _safe_rect.end.x - _details_width
		_details.reset_size()
		_details.size.x = _details_width
		await get_tree().process_frame
		_details.size.x = _details_width
		await get_tree().process_frame
		needed = _details.get_combined_minimum_size().y
	_details.size = Vector2(_details_width, minf(needed, available))
	_details.position.y = _details_bottom - _details.size.y
	# Last-resort guard: never draw text outside the fitted panel.
	_details.clip_contents = needed > available + 0.5
	_bottom_gradient.position.y = maxf(0.0, _details.position.y - 250.0)
	_bottom_gradient.size = Vector2(size.x, size.y - _bottom_gradient.position.y)
	_fitting = false


func _apply_tier() -> void:
	var district_size: int = [30, 21, 18, 17, 17][_tier]
	var title_size: int = [66, 44, 36, 30, 26][_tier]
	var machine_size: int = [29, 20, 18, 16, 16][_tier]
	var back_size: Vector2 = [Vector2(192, 96), Vector2(176, 84), Vector2(160, 76), Vector2(144, 72), Vector2(144, 72)][_tier]
	var back_font: int = [32, 23, 20, 18, 18][_tier]
	var objective_size: int = [32, 23, 20, 18, 18][_tier]
	var star_size: float = [44.0, 30.0, 26.0, 22.0, 19.0][_tier]
	var separation: int = [13, 9, 6, 4, 0][_tier]
	var tutorial_size: int = [29, 20, 18, 16, 14][_tier]
	var earned_size: int = [31, 22, 20, 18, 18][_tier]
	var start_height: float = [110.0, 96.0, 88.0, 80.0, 64.0][_tier]
	var start_font: int = [36, 26, 23, 20, 20][_tier]
	if _portrait and _safe_rect.size.x < 480.0 and _tier >= 3:
		# Narrow portrait cannot widen to compensate; keep the previous
		# smallest-tier sizes, which provably fit long contract text.
		district_size = 16 if _tier == 3 else 14
		machine_size = 15 if _tier == 3 else 13
		back_size = Vector2(112, 42) if _tier == 3 else Vector2(96, 36)
		back_font = 17 if _tier == 3 else 15
		objective_size = 17 if _tier == 3 else 15
		tutorial_size = 15 if _tier == 3 else 13
		earned_size = 17 if _tier == 3 else 15
		start_height = 56.0 if _tier == 3 else 48.0
		start_font = 19 if _tier == 3 else 17
	_district_label.add_theme_font_size_override("font_size", district_size)
	_title_label.add_theme_font_size_override("font_size", title_size)
	_machine_label.add_theme_font_size_override("font_size", machine_size)
	_back_button.custom_minimum_size = back_size
	_back_button.add_theme_font_size_override("font_size", back_font)
	for label in _objective_labels:
		label.add_theme_font_size_override("font_size", objective_size)
	for star in _objective_stars:
		star.custom_minimum_size = Vector2(star_size, star_size)
	_details.add_theme_constant_override("separation", separation)
	_tutorial_label.add_theme_font_size_override("font_size", tutorial_size)
	if _record_label:
		_record_label.add_theme_font_size_override("font_size", clampi(earned_size - 3, 14, 24))
		_record_label.visible = _tier < 4
	if _chips:
		_chips.visible = _tier < 4
		var chip_size := clampi(objective_size - 4, 14, 21)
		for plate in _chips.get_children():
			for child in plate.get_children():
				if child is Label:
					child.add_theme_font_size_override("font_size", chip_size)
	_earned_label.add_theme_font_size_override("font_size", earned_size)
	_mark_label.add_theme_font_size_override("font_size", earned_size)
	_mark_label.visible = _tier < 4
	if _daily_label:
		_daily_label.add_theme_font_size_override("font_size", earned_size)
		_daily_label.visible = _tier < 4
	# At the smallest tier the daily bonus merges into the earnings line
	# instead of disappearing: paid facts are never hidden.
	_earned_label.text = _earned_base if _tier < 4 or _daily_text.is_empty() \
		else "%s · %s" % [_earned_base, _daily_text]
	_start_button.custom_minimum_size.y = start_height
	_start_button.add_theme_font_size_override("font_size", start_font)


## Real restrictions only: each chip is read from the contract resource, so
## a job never advertises a rule it does not have.
func _restriction_chips(spec: Spec, extra: int) -> void:
	var items: Array = []
	if spec.time_limit > 0:
		items.append(["%ds clock" % int(spec.time_limit + extra), Color("#ff9f6b")])
	if spec.swing_limit > 0:
		items.append(["%d swings" % spec.swing_limit, Color("#ff9f6b")])
	if not spec.protected_objects.is_empty():
		items.append(["%d protected" % spec.protected_objects.size(), Color("#86c5ff")])
	if not spec.braced.is_empty():
		items.append(["order lock", Color("#86c5ff")])
	if spec.chain_goal > 0:
		items.append(["chain x%d" % spec.chain_goal, GOLD])
	if spec.clearance_zone.has_area():
		items.append(["clear the lane", Color("#65c993")])
	if spec.recovery_zone.has_area():
		items.append(["salvage zone", Color("#65c993")])
	if spec.restricted.has_area():
		items.append(["restricted area", Color("#ff9f6b")])
	if spec.tnt_charges > 0:
		items.append(["TNT x%d" % spec.tnt_charges, GOLD])
	if items.is_empty():
		return
	_chips = HFlowContainer.new()
	_chips.add_theme_constant_override("h_separation", 8)
	_chips.add_theme_constant_override("v_separation", 6)
	_chips.mouse_filter = MOUSE_FILTER_IGNORE
	_details.add_child(_chips)
	for item: Array in items:
		var tint: Color = item[1]
		var plate := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#0e1a23cc")
		style.border_color = Color(tint, 0.55)
		style.set_border_width_all(1)
		style.set_corner_radius_all(9)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		plate.add_theme_stylebox_override("panel", style)
		plate.mouse_filter = MOUSE_FILTER_IGNORE
		_chips.add_child(plate)
		var chip := Label.new()
		chip.text = item[0]
		chip.add_theme_font_size_override("font_size", 19)
		chip.add_theme_color_override("font_color", tint)
		chip.mouse_filter = MOUSE_FILTER_IGNORE
		plate.add_child(chip)


func _gradient(visual: TextureRect, top: Color, bottom: Color) -> void:
	var ramp := Gradient.new()
	if bottom.a > top.a:
		ramp.add_point(0.42, Color("#0c161fd4"))
	ramp.set_color(0, top)
	ramp.set_color(ramp.get_point_count() - 1, bottom)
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
	label.add_theme_color_override("font_outline_color", Color("#0e161ee6"))
	label.add_theme_constant_override("outline_size", 4)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
