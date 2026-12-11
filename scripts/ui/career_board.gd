extends PanelContainer

signal closed
signal site_chosen(index: int)
signal settings_changed

const Progress := preload("res://scripts/gameplay/career_progress.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const SitePreview := preload("res://scripts/ui/site_preview.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const BRAND := preload("res://assets/branding/demolition-king-logo.png")
const ON := preload("res://assets/awards/star-earned.png")
const OFF := preload("res://assets/awards/star-locked.png")
const ART := {
	"Bronze": preload("res://assets/awards/medal-bronze.png"),
	"Silver": preload("res://assets/awards/medal-silver.png"),
	"Gold": preload("res://assets/awards/medal-gold.png"),
	"Platinum": preload("res://assets/awards/medal-platinum.png"),
	"Legendary": preload("res://assets/awards/medal-legendary.png")}
var preferences: Preferences
var _save: Save
var _list: VBoxContainer
var _tabs: TabBar
var _scroll: ScrollContainer
var _summary: Label
const CONTRACTS_PER_PAGE := 4
var _contract_page := 0
var _briefing := false
var _compact := false
var _briefing_body: BoxContainer
var _briefing_preview: SitePreview
var _briefing_objectives: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", _surface("#141e25", "#c49a52", 28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	column.add_child(header)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#ffffff", "#dcc17b", 10))
	header.add_child(plate)
	var logo := _texture(BRAND, Vector2(88, 88))
	plate.add_child(logo)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(headings)
	_label(headings, "DEMOLITION KING", 37, Color("#ffda85"))
	_summary = _label(headings, "", 24)
	var close := Button.new()
	close.text = "Back to site"
	close.custom_minimum_size = Vector2(177, 64)
	close.add_theme_font_size_override("font_size", 26)
	header.add_child(close)
	close.pressed.connect(func() -> void:
		if _briefing:
			_draw_tab(_tabs.current_tab)
		else:
			closed.emit())
	_tabs = TabBar.new()
	_tabs.add_theme_font_size_override("font_size", 29)
	for state: String in ["selected", "unselected", "hovered"]:
		var active := state != "unselected"
		var style := _surface("#293b46" if active else "#18242c", "#b99252" if active else "#34434d", 17)
		style.content_margin_left = 27
		style.content_margin_right = 27
		_tabs.add_theme_stylebox_override("tab_" + state, style)
	_tabs.add_theme_color_override("font_selected_color", Color("#ffda85"))
	for title in ["Contracts", "Trophy Room", "Career"]:
		_tabs.add_tab(title)
	column.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	_tabs.tab_changed.connect(_draw_tab)
	hide()


func show_career(save: Save) -> void:
	_save = save
	var profile := save.career()
	_summary.text = "%s   /   %d XP   /   %d coins" % [Progress.rank(int(profile.xp)), int(profile.xp), save.coins()]
	show()
	_draw_tab(_tabs.current_tab)


func set_compact(value: bool) -> void:
	_compact = value
	if not is_instance_valid(_briefing_body):
		return
	_briefing_body.vertical = value
	_briefing_preview.custom_minimum_size = Vector2(0, 515) if value else Vector2(440, 320)
	_briefing_objectives.custom_minimum_size.x = 0 if value else 510


func _reset_list() -> void:
	_briefing_body = null
	_briefing_preview = null
	_briefing_objectives = null
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0


func _draw_tab(tab: int) -> void:
	if not _save:
		return
	_briefing = false
	_tabs.show()
	_reset_list()
	var profile := _save.career()
	match tab:
		1: _trophies(profile)
		2: _career(profile)
		_: _contracts(profile)


func _contracts(profile: Dictionary) -> void:
	var first := _contract_page * CONTRACTS_PER_PAGE
	var last := mini(first + CONTRACTS_PER_PAGE, Catalog.ORDER.size())
	for row_index in range(first, last):
		var index := Catalog.ORDER[row_index]
		var spec := Catalog.SPECS[index]
		var row := _row()
		var copy := _copy(row)
		_label(copy, spec.title, 31)
		_label(copy, "%s   /   %s" % [spec.district, spec.category_name()], 22, Color("#b9c6ce"))
		var record: Dictionary = profile.records.get(spec.id, {})
		if not record.is_empty():
			var swings := int(record.swings)
			_label(copy, "Best  %d%% demolition  ·  %d %s" % [int(record.score), swings,
				"swing" if swings == 1 else "swings"], 21, Color("#efc774"))
		for star in range(3):
			row.add_child(_texture(ON if star < _save.best(spec.id) else OFF, Vector2(43, 43)))
		var inspect := Button.new()
		inspect.text = "Briefing"
		inspect.custom_minimum_size = Vector2(142, 68)
		inspect.add_theme_font_size_override("font_size", 25)
		row.add_child(inspect)
		inspect.pressed.connect(show_briefing.bind(index))
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 12)
	_list.add_child(pages)
	_page_button(pages, "Previous", _contract_page - 1, first > 0)
	var range_label := _label(pages, "%d–%d of %d" % [first + 1, last, Catalog.ORDER.size()], 23)
	range_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	range_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	range_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_button(pages, "More contracts", _contract_page + 1, last < Catalog.ORDER.size())


func _page_button(row: HBoxContainer, label: String, target: int, enabled: bool) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(230, 64)
	button.add_theme_font_size_override("font_size", 25)
	button.disabled = not enabled
	row.add_child(button)
	button.pressed.connect(func() -> void:
		_contract_page = target
		_draw_tab(0))


func show_briefing(index: int) -> void:
	var spec := Catalog.SPECS[index]
	_briefing = true
	_tabs.hide()
	_reset_list()
	_label(_list, spec.title, 44, Color("#ffda85"))
	_label(_list, "%s   /   %s   /   %s" % [spec.district, spec.category_name(), spec.machine], 24)
	var body := BoxContainer.new()
	_briefing_body = body
	body.add_theme_constant_override("separation", 24)
	_list.add_child(body)
	var inspect := VBoxContainer.new()
	inspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(inspect)
	var preview := SitePreview.new()
	_briefing_preview = preview
	inspect.add_child(preview)
	preview.present(spec)
	_label(inspect, "Drag to inspect the site", 21, Color("#b9c6ce"))
	var objectives := _copy(body)
	_briefing_objectives = objectives
	set_compact(_compact)
	objectives.add_theme_constant_override("separation", 11)
	var tasks := [spec.primary, spec.efficiency, spec.mastery_label]
	for index_in_tasks in range(tasks.size()):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		objectives.add_child(line)
		line.add_child(_texture(ON, Vector2(34, 34)))
		var label := _label(line, tasks[index_in_tasks], 25)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tip := _label(objectives, spec.tutorial, 22, Color("#b9c6ce"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var best := _save.best(spec.id)
	_label(objectives, "Potential earnings   %d–%d coins" % [Rules.reward(1, best), Rules.reward(3, best)], 23, Color("#ffd481"))
	var play := Button.new()
	play.text = "Replay contract" if best > 0 else "Begin contract"
	play.custom_minimum_size.y = 72
	play.add_theme_font_size_override("font_size", 27)
	objectives.add_child(play)
	play.pressed.connect(func() -> void: site_chosen.emit(index))
	play.grab_focus()


func _trophies(profile: Dictionary) -> void:
	for medal: Dictionary in Progress.MEDALS:
		var earned: String = profile.earned.get(medal.id, "")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		_list.add_child(row)
		var emblem := _texture(ART[medal.tier], Vector2(88, 88))
		emblem.modulate = Color.WHITE if not earned.is_empty() else Color("#929699")
		row.add_child(emblem)
		var copy := _copy(row)
		_label(copy, medal.name, 29, Color("#f2d08a"))
		_label(copy, "%s · %s" % [medal.tier, medal.detail], 23, Color("#c0cbd1"))
		var current := mini(int(profile[medal.metric]), int(medal.goal))
		_label(row, ("%d / %d   Locked" % [current, medal.goal]) if earned.is_empty() else "Earned " + earned, 23)
		_list.add_child(HSeparator.new())


func _career(profile: Dictionary) -> void:
	var xp := int(profile.xp)
	var title := _copy(_row())
	_label(title, "Operator rank", 34, Color("#ffd47c"))
	var next := 0
	for threshold: int in Progress.RANK_XP:
		if threshold > xp:
			next = threshold
			break
	_label(title, "%s · %d / %d XP" % [Progress.rank(xp), xp, next] if next > 0 else
		"%s · %d XP" % [Progress.rank(xp), xp], 25)
	var gear := _copy(_row())
	_label(gear, "Precision Hoist   /   %s" % ("Equipped" if xp >= Progress.HOIST_XP else "180 XP"), 27)
	_label(gear, "Faster cable height adjustments.", 22, Color("#c0cbd1"))
	_label(gear, "Foundry Gold finish   /   %s" % ("Equipped" if xp >= Progress.PAINT_XP else "360 XP"), 27)
	_label(gear, "Polished gold crane body finish.", 22, Color("#c0cbd1"))
	var options := _row()
	_option(options, "Reduce motion", preferences.reduced, func(value: bool) -> void: preferences.reduced = value)
	_option(options, "Vibration", preferences.vibration, func(value: bool) -> void: preferences.vibration = value)
	_option(options, "Audio", preferences.audio, func(value: bool) -> void: preferences.audio = value)
	if OS.has_feature("mobile"):
		var display := _row()
		var title_label := _label(display, "Screen orientation", 25)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var picker := OptionButton.new()
		picker.custom_minimum_size = Vector2(240, 65)
		picker.add_theme_font_size_override("font_size", 25)
		for choice in ["Follow device", "Portrait", "Landscape"]:
			picker.add_item(choice)
		display.add_child(picker)
		picker.get_popup().add_theme_font_size_override("font_size", 25)
		picker.select(preferences.orientation)
		picker.item_selected.connect(preferences.set_orientation)


func _option(row: HBoxContainer, title: String, enabled: bool, apply: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.button_pressed = enabled
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.add_theme_font_size_override("font_size", 24)
	toggle.custom_minimum_size.y = 62
	row.add_child(toggle)
	toggle.toggled.connect(func(value: bool) -> void:
		apply.call(value)
		preferences.save_settings()
		settings_changed.emit())


func _row() -> HBoxContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#23303a", "#384650", 12))
	_list.add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	plate.add_child(row)
	return row


func _copy(row: BoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	return column


func _label(parent: Control, title: String, size: int, tint := Color("#edf2f5")) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _texture(asset: Texture2D, size: Vector2) -> TextureRect:
	var item := TextureRect.new()
	item.texture = asset
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.custom_minimum_size = size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


func _surface(bg: String, edge: String, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg)
	style.border_color = Color(edge)
	style.border_width_top = 2
	style.set_corner_radius_all(6)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style
