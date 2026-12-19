extends PanelContainer

const Foundry := preload("res://scripts/ui/components/foundry.gd")
const GestureSettings := preload("res://scripts/ui/gesture_settings.gd")
var pause_controls: GestureSettings

signal closed
signal site_chosen(index: int)
signal settings_changed
signal briefing_changed

const Shop := preload("res://scripts/gameplay/workshop.gd")
const Progress := preload("res://scripts/gameplay/career_progress.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Briefing := preload("res://scripts/ui/contract_briefing.gd")
const SitePreview := preload("res://scripts/ui/site_preview.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const DailyJob := preload("res://scripts/gameplay/daily_job.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const Loc := preload("res://scripts/ui/localization.gd")
var _headline: Label
var _missing := false
var _garage_view := 0
var _settings_view := 0
var _inspection := ""
var _shown_machine := ""
const FLEET := {
	"Crane": preload("res://assets/ui/foundry/crane.png"),
	"Excavator": preload("res://assets/ui/foundry/excavator.png"),
	"Bulldozer": preload("res://assets/ui/foundry/bulldozer.png"),
}
var _trophy_tier := ""
var _trophy_detail := ""
var _offer_id := ""
var _offer_tier := -1
var _test_player: AudioStreamPlayer
const ON := preload("res://assets/awards/star-earned.png")
const OFF := preload("res://assets/awards/star-locked.png")
const ART := {
	"Bronze": preload("res://assets/awards/medal-bronze.png"),
	"Silver": preload("res://assets/awards/medal-silver.png"),
	"Gold": preload("res://assets/awards/medal-gold.png"),
	"Platinum": preload("res://assets/awards/medal-platinum.png"),
	"Legendary": preload("res://assets/awards/medal-legendary.png")}
const TIER_RANK := {"Bronze": 0, "Silver": 1, "Gold": 2, "Platinum": 3, "Legendary": 4}
const TIER_TINT := {"Bronze": Color("#d29a5b"), "Silver": Color("#cfdae2"),
	"Gold": Color("#ffd43b"), "Platinum": Color("#9fe8e1"), "Legendary": Color("#ff9f6b")}
var preferences: Preferences
var _save: Save
var _list: VBoxContainer
const TABS := ["Contracts", "Trophy Room", "Career", "Garage", "Settings", "Store"]
var _tabs: HBoxContainer
var _selected_tab := 0
var _tab_buttons: Array[Button] = []
var _close: Button
var _pager: HBoxContainer
var _scroll: ScrollContainer
var _summary: Label
var _contract_page := 0
var _page_size := 4
var _district := ""
var _catalog: VBoxContainer
var _briefing_page: Briefing
var _safe: Rect2
var _portrait := false
var _catalog_style: StyleBoxFlat
var _store_preview: SitePreview
var _home_preview: SitePreview
var _panel_size := Vector2(1400, 930)
var return_to_home := false
var close_label := "Back to site"
var exit_to_menu := false
const VIEWS := {"contracts": 0, "trophies": 1, "career": 2, "garage": 3, "settings": 4, "store": 5}


func _ready() -> void:
	_catalog_style = _surface("#111e30ee", "#ffbd37", 26)
	_catalog_style.set_border_width_all(3)
	_catalog_style.set_corner_radius_all(30)
	_catalog_style.shadow_size = 14
	_catalog_style.shadow_color = Color("#0a182777")
	add_theme_stylebox_override("panel", _catalog_style)
	var column := VBoxContainer.new()
	_catalog = column
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	column.add_child(header)

	var crest := TextureRect.new()
	crest.name = "Crest"
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(94, 94)
	header.add_child(crest)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(headings)
	_headline = _label(headings, "", 54, Color("#eab83f"))
	_headline.theme_type_variation = &"Title"
	_summary = _label(headings, "", 28)
	_close = _button(header, "Back to site", func() -> void: closed.emit())
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	for index in range(TABS.size()):
		var tab := _button(_tabs, TABS[index], _draw_tab.bind(index))
		# One equal-width row at every aspect: no orphan tab on a second line.
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(0, 84)
		tab.add_theme_font_size_override("font_size", 21)
		_tab_buttons.append(tab)
	column.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.scroll_deadzone = 14
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.resized.connect(_layout_scroll)
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	hide()


func show_career(save: Save) -> void:
	_save = save
	var profile := save.career()
	_summary.text = "%s   /   %d XP   /   %d coins" % [Progress.rank(int(profile.xp)), int(profile.xp), save.coins()]
	show()
	_draw_tab(_selected_tab)


func show_home(initial_site: int) -> void:
	_reset_list()
	_tabs.hide()
	_close.hide()
	var resume := _save.next_uncleared_site(initial_site)
	var preview := SitePreview.new()
	_home_preview = preview
	preview.size_flags_vertical = Control.SIZE_FILL
	preview.custom_minimum_size = Vector2(300, 405)
	_list.add_child(preview)
	preview.present_machine(preferences.foundry_gold and int(_save.career().xp) >= Progress.PAINT_XP)
	if int(_save.career().xp) >= Progress.HAZARD_XP and preferences.hazard:
		preview.set_finish(false, false, true)
	var title := _label(_list, Catalog.SPECS[resume].title, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var district := _label(_list, Catalog.SPECS[resume].district + " district", 23, Color("#eab83f"))
	district.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions := HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("h_separation", 14)
	_list.add_child(actions)
	_button(actions, "Continue career", show_briefing.bind(resume), true).grab_focus()
	_button(actions, "Contracts", display_contracts)
	_button(actions, "Garage", _draw_tab.bind(3))
	_button(actions, "Settings", _draw_tab.bind(4))
	_layout_scroll.call_deferred()


func _layout_scroll() -> void:
	if is_instance_valid(_home_preview):
		_home_preview.custom_minimum_size.y = clampf(_panel_size.y * 0.56, 280.0, 1130.0)
	elif _selected_tab == 0 and _catalog.visible and _save:
		var available := clampi(floori((_panel_size.y - 545.0) / 150.0), 2, 9)
		if available != _page_size:
			_contract_page = floori(float(_contract_page * _page_size) / available)
			_page_size = available
			_draw_tab(0)


func layout_catalog(bounds: Vector2) -> void:
	_panel_size = bounds
	_layout_scroll.call_deferred()
	_fit_store_preview()


func _fit_store_preview() -> void:
	if not is_instance_valid(_store_preview):
		return
	# Always show the machine preview; scale it to the panel instead of
	# hiding it on short (landscape) panels where buying happens.
	_store_preview.visible = true
	_store_preview.custom_minimum_size.y = clampf(_panel_size.y * 0.34, 210.0, 640.0) if _panel_size.y > 0.0 else 325.0


func is_briefing() -> bool:
	return is_instance_valid(_briefing_page)


func layout_briefing(safe: Rect2, portrait: bool) -> void:
	_safe = safe
	_portrait = portrait
	if is_briefing():
		_briefing_page.layout.call_deferred(safe, portrait)


func display_contracts() -> void:
	_draw_tab(0)


func open_view(view: String) -> void:
	_draw_tab(int(VIEWS.get(view, 0)))


func _reset_list() -> void:
	_offer_id = ""
	_offer_tier = -1
	if is_instance_valid(_pager):
		_catalog.remove_child(_pager)
		_pager.queue_free()
		_pager = null
	_home_preview = null
	_store_preview = null
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0


func _draw_tab(tab: int) -> void:
	if not _save:
		return
	if is_briefing():
		remove_child(_briefing_page)
		_briefing_page.queue_free()
		_briefing_page = null
	_catalog.show()
	_tabs.show()
	_close.show()
	_close.text = close_label if exit_to_menu else ("Home" if return_to_home else "Back to site")
	_selected_tab = tab
	if tab != 3:
		_inspection = ""
	if tab != 1:
		_trophy_detail = ""
	_headline.text = TABS[tab].to_upper()
	(_headline.get_parent().get_parent().get_node("Crest") as TextureRect).texture = Foundry.icon(TABS[tab])
	for index in range(_tab_buttons.size()):
		_tab_buttons[index].theme_type_variation = &"PrimaryButton" if index == tab else &"Button"
		Foundry.style(_tab_buttons[index], index == tab)
	add_theme_stylebox_override("panel", _catalog_style)
	briefing_changed.emit()
	_reset_list()
	var profile := _save.career()
	match tab:
		1: _trophies(profile)
		2: _career(profile)
		3: _garage(profile)
		4: _settings()
		5: _store(profile)
		_: _contracts(profile)
	_layout_scroll.call_deferred()


func _district_sites() -> Array:
	return Catalog.ORDER.filter(func(index: int) -> bool:
		return _district.is_empty() or Catalog.SPECS[index].district == _district)


func _contracts(profile: Dictionary) -> void:
	if Save.sandbox:
		_free_demolition(profile)
		return
	var sites := _district_sites()
	var ordered: Array[int] = []
	for index: int in sites:
		if not _missing or _save.best(Catalog.SPECS[index].id) < 3:
			ordered.append(index)
	_contract_page = clampi(_contract_page, 0, maxi(0, ceili(float(ordered.size()) / _page_size) - 1))
	var first := _contract_page * _page_size
	var last := mini(first + _page_size, ordered.size())
	# Illustrated district selector: real contract renders, not invented art.
	var districts := HBoxContainer.new()
	districts.add_theme_constant_override("separation", 10)
	_list.add_child(districts)
	for district: String in ["", "Residential", "Commercial", "Industrial"]:
		_district_card(districts, district, {
			"": "stack_yard", "Residential": "cedar_house",
			"Commercial": "warehouse_row", "Industrial": "kings_contract"}[district],
			_district_detail(district))
	_district_summary(sites)
	if ordered.is_empty():
		_label(_list, "All stars earned. Choose another district or show all contracts to replay.", 31, Color("#65c993"))
		return
	for row_index in range(first, last):
		var index: int = ordered[row_index]
		var spec := Catalog.SPECS[index]
		var best := _save.best(spec.id)
		var row := _row()
		row.add_child(_thumb_rect(spec.id, Vector2(224, 126)))
		var copy := _copy(row)
		_label(copy, "%02d    %s" % [Catalog.ORDER.find(index) + 1, spec.title], 37).theme_type_variation = &"Display"
		_label(copy, "%s   /   %s" % [spec.district, spec.category_name()], 25, Color("#b9c6ce"))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		copy.add_child(line)
		line.add_child(_star_row(best))
		_label(line, "Difficulty", 21, Color("#8fa3b1")).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(_difficulty_bars(_difficulty(spec)))
		var record: Dictionary = profile.records.get(spec.id, {})
		if not record.is_empty():
			var swings := int(record.swings)
			var unit := "move" if spec.collection_bay.has_area() else "swing"
			var mark_suffix := "  ·  â—† King's Mark" if bool(record.get("mark", false)) else ""
			_label(copy, "Best  %d%% demolition  ·  %d %s%s" % [int(record.score), swings,
				unit if swings == 1 else unit + "s", mark_suffix], 23, Color("#efc774"))
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", 4)
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(side)
		_chip(side, "%d–%d coins" % [Rules.reward(1, best), Rules.reward(3, best)], Color("#ffd43b"))
		_chip(side, "%d–%d XP" % [Progress.xp_grant(1, best), Progress.xp_grant(3, best)], Color("#46a5ff"))
		var inspect := Button.new()
		inspect.text = "Play free" if Save.sandbox else ("Replay" if best > 0 else "Play")
		inspect.custom_minimum_size = Vector2(176, 112)
		inspect.theme_type_variation = &"PrimaryButton"
		inspect.add_theme_font_size_override("font_size", 29)
		side.add_child(inspect)
		inspect.pressed.connect(show_briefing.bind(index))
	if ordered.size() <= _page_size:
		return
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 12)
	_pager = pages
	_catalog.add_child(pages)
	_page_button(pages, "Previous", _contract_page - 1, first > 0)
	var range_label := _label(pages, "%d–%d of %d" % [first + 1, last, ordered.size()], 23)
	range_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	range_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	range_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_button(pages, "More contracts", _contract_page + 1, last < ordered.size())


## Free Demolition selector: the sandbox never settles, so it shows no
## stars, rewards or records - only what the site contains and a way in.
func _free_demolition(profile: Dictionary) -> void:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#5A93C8", 18))
	_list.add_child(plate)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	plate.add_child(head)
	_label(head, Loc.text("free.title"), 46, Color("#ffd43b")).theme_type_variation = &"Display"
	_label(head, Loc.text("free.note"), 24, Color("#c0cbd1"))
	var leave := _button(head, Loc.text("free.exit"), _leave_free_demolition)
	leave.custom_minimum_size.y = 84
	var xp := int(profile.xp)
	var preview := SitePreview.new()
	preview.custom_minimum_size.y = 300
	_list.add_child(preview)
	preview.present_machine(xp >= Progress.PAINT_XP and preferences.foundry_gold, false, false)
	var coastal := preferences.coastal and _save.tier("coast") > 0
	if xp >= Progress.HAZARD_XP and preferences.hazard:
		preview.set_finish(false, false, true)
	elif coastal:
		preview.set_finish(false, true)
	_section(Loc.text("free.machine"))
	var cards := GridContainer.new()
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 8)
	_list.add_child(cards)
	var arm_sites := Catalog.SPECS.filter(func(s) -> bool: return s.allows_excavator).size()
	var dozer_sites := Catalog.SPECS.filter(func(s) -> bool: return s.collection_bay.has_area()).size()
	_machine_card(cards, "Crane", Loc.format("free.sites", [Catalog.SPECS.size()]),
		Loc.text("free.ready"), Color("#ffd43b"))
	_machine_card(cards, "Excavator", Loc.format("free.sites", [arm_sites]),
		Loc.text("free.career_only"), Color("#8a97a1"))
	_machine_card(cards, "Bulldozer", Loc.format("free.sites", [dozer_sites]),
		Loc.text("free.career_only"), Color("#8a97a1"))
	_label(_list, Loc.text("free.crane_note"), 21, Color("#8a97a1"))
	_section(Loc.text("free.finish"))
	var finish := Loc.text("free.foundry") if preferences.foundry_gold and xp >= Progress.PAINT_XP \
		else Loc.text("free.standard")
	if xp >= Progress.HAZARD_XP and preferences.hazard:
		finish = Loc.text("free.hazard")
	elif coastal:
		finish = Loc.text("free.coastal")
	_label(_list, finish, 24, Color("#c0cbd1"))
	var districts := HFlowContainer.new()
	districts.add_theme_constant_override("h_separation", 8)
	districts.add_theme_constant_override("v_separation", 8)
	_list.add_child(districts)
	for district: String in ["", "Residential", "Commercial", "Industrial"]:
		var chip := _button(districts, Loc.text("free.all_districts") if district.is_empty() else district,
			_open_district.bind(district), district == _district)
		chip.custom_minimum_size.y = 76
		chip.add_theme_font_size_override("font_size", 22)
	var sites := _district_sites()
	_contract_page = clampi(_contract_page, 0, maxi(0, ceili(float(sites.size()) / _page_size) - 1))
	var first := _contract_page * _page_size
	var last := mini(first + _page_size, sites.size())
	for row_index in range(first, last):
		var index: int = sites[row_index]
		var spec := Catalog.SPECS[index]
		var row := _row()
		row.add_child(_thumb_rect(spec.id, Vector2(224, 126)))
		var copy := _copy(row)
		_label(copy, "%02d    %s" % [Catalog.ORDER.find(index) + 1, spec.title], 33).theme_type_variation = &"Display"
		var facts := "%s   /   %s   ·   %d%% target" % [spec.district, spec.category_name(), spec.target_percent]
		if not spec.protected_objects.is_empty():
			facts += "   ·   %d protected" % spec.protected_objects.size()
		_label(copy, facts, 23, Color("#b9c6ce"))
		var go := Button.new()
		go.text = Loc.text("free.play")
		go.theme_type_variation = &"PrimaryButton"
		go.custom_minimum_size = Vector2(168, 105)
		go.add_theme_font_size_override("font_size", 26)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(go)
		go.pressed.connect(show_briefing.bind(index))
	if sites.size() <= _page_size:
		return
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 12)
	_pager = pages
	_catalog.add_child(pages)
	_page_button(pages, "Previous", _contract_page - 1, first > 0)
	var range_label := _label(pages, "%d–%d of %d" % [first + 1, last, sites.size()], 23)
	range_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	range_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	range_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_button(pages, "More contracts", _contract_page + 1, last < sites.size())


func _leave_free_demolition() -> void:
	Save.sandbox = false
	closed.emit()


func _thumbnail(id: String) -> Texture2D:
	var path := "res://assets/ui/thumbnails/%s.jpg" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Fixed-aspect framed render. The frame never stretches with the row, so
## the artwork stays a clean landscape crop instead of a tall squeezed card.
func _thumb_rect(id: String, size: Vector2) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = size
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1B3A5C")
	style.border_color = Color("#5A93C8")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	frame.add_theme_stylebox_override("panel", style)
	var thumb := TextureRect.new()
	thumb.texture = _thumbnail(id)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.custom_minimum_size = size
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(thumb)
	return frame


func _district_detail(district: String) -> String:
	var stars := 0
	var count := 0
	for index: int in Catalog.ORDER:
		var spec := Catalog.SPECS[index]
		if district.is_empty() or spec.district == district:
			count += 1
			stars += _save.best(spec.id)
	return "%d sites   ·   %d stars" % [count, stars]


func _district_card(parent: Control, district: String, art: String, detail := "") -> void:
	var selected := district == _district
	var card := Button.new()
	card.theme_type_variation = &"PrimaryButton" if selected else &"GameButtonSecondary"
	card.custom_minimum_size = Vector2(0, 196)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10
	box.offset_right = -10
	box.offset_top = 8
	box.offset_bottom = -8
	card.add_child(box)
	var image := TextureRect.new()
	image.texture = _thumbnail(art)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.custom_minimum_size.y = 102
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(image)
	var title := Label.new()
	title.text = "All districts" if district.is_empty() else district
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#182129") if selected else Color("#fff5df"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	if not detail.is_empty():
		var sub := Label.new()
		sub.text = detail
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 18)
		sub.add_theme_color_override("font_color", Color("#5c4300") if selected else Color("#c0cbd1"))
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(sub)
	card.pressed.connect(_open_district.bind(district))


func _district_summary(sites: Array) -> void:
	var done := 0
	var earned := 0
	for index: int in sites:
		var stars := _save.best(Catalog.SPECS[index].id)
		earned += stars
		if stars > 0:
			done += 1
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#5A93C8", 16))
	_list.add_child(plate)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	plate.add_child(line)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(copy)
	_label(copy, "%s contracts" % (_district if not _district.is_empty() else "All"), 30, Color("#f2d08a"))
	_label(copy, "%d / %d completed   ·   %d / %d stars" % [done, sites.size(), earned, sites.size() * 3],
		24, Color("#b9c6ce"))
	var bar := ProgressBar.new()
	bar.max_value = maxi(sites.size(), 1)
	bar.value = done
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(bar)
	_button(line, "Show all" if _missing else "Missing stars", func() -> void:
		_missing = not _missing
		_open_district(_district), _missing)


# Derived difficulty (documented in docs/SCREEN_SPECIFICATIONS.md): one pip
# for every job, one for large structures, one for any hard constraint.
func _difficulty(spec) -> int:
	var level := 1
	if spec.pieces.size() >= 8:
		level += 1
	if spec.swing_limit > 0 or spec.time_limit > 0.0 or spec.chain_goal > 0 \
			or not spec.protected_objects.is_empty() or not spec.braced.is_empty() \
			or spec.recovery_zone.has_area() or spec.clearance_zone.has_area():
		level += 1
	return clampi(level, 1, 3)


func _difficulty_bars(level: int) -> HBoxContainer:
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in range(3):
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(30, 11)
		bar.color = Color("#ffd43b") if index < level else Color("#4a5864")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.add_child(bar)
	return bars


func _star_row(earned: int) -> HBoxContainer:
	var stars := HBoxContainer.new()
	stars.add_theme_constant_override("separation", 2)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for star in range(3):
		stars.add_child(_texture(ON if star < earned else OFF, Vector2(42, 42)))
	return stars


func _chip(parent: Control, text: String, tint: Color) -> Label:
	var chip := Label.new()
	chip.text = text
	chip.add_theme_font_size_override("font_size", 24)
	chip.add_theme_color_override("font_color", tint)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(chip)
	return chip


func _open_district(district: String) -> void:
	_district = district
	_contract_page = 0
	_draw_tab(0)


func _page_button(row: HBoxContainer, label: String, target: int, enabled: bool) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(240, 96)
	button.add_theme_font_size_override("font_size", 25)
	button.disabled = not enabled
	row.add_child(button)
	button.pressed.connect(func() -> void:
		_contract_page = target
		_draw_tab(0))


func show_briefing(index: int) -> void:
	if Save.sandbox:
		# Free Demolition starts the site immediately, stakes-free.
		site_chosen.emit(index)
		return
	var spec := Catalog.SPECS[index]
	_catalog.hide()
	if is_briefing():
		remove_child(_briefing_page)
		_briefing_page.queue_free()
	var blank := StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", blank)
	_briefing_page = Briefing.new()
	add_child(_briefing_page)
	var best := _save.best(spec.id)
	var award := "Potential earnings   %d–%d coins" % [Rules.reward(1, best), Rules.reward(3, best)]
	var use_arm := spec.allows_excavator and preferences.excavator and int(_save.career().xp) >= Progress.EXCAVATOR_XP
	var use_dozer := spec.collection_bay.has_area() and preferences.bulldozer and int(_save.career().xp) >= Progress.DOZER_XP
	var extra := 0
	if preferences.overtime and spec.time_limit > 0 and _save.tier("overtime") > 0:
		extra = Shop.ITEMS.overtime.step
		award += "   ·   +5s shift"
	var daily_text := ""
	var profile := _save.career()
	var record_text := ""
	var record: Dictionary = profile.records.get(spec.id, {})
	if not record.is_empty():
		var swings := int(record.swings)
		var unit := "move" if spec.collection_bay.has_area() else "swing"
		record_text = "Best   %d / 3 stars   ·   %d%% demolition   ·   %d %s%s" % [
			best, int(record.score), swings, unit if swings == 1 else unit + "s",
			"   ·   â—† Mark" if bool(record.get("mark", false)) else ""]
	var effective := DailyJob.effective_date(profile)
	var daily_pick := DailyJob.pick(effective, DailyJob.eligible_sites(_save.best_all()))
	if not daily_pick.is_empty() and int(daily_pick.site) == index \
			and str(profile.get("daily", {}).get("last", "")) != effective:
		daily_text = "Today's Job — %s · +%d coins" % [
			DailyJob.modifier_label(str(daily_pick.modifier)), DailyJob.BONUS]
	_briefing_page.present(spec, award, best > 0, use_arm, use_dozer, extra, daily_text,
		record_text, preferences.reduced)
	_briefing_page.back.connect(display_contracts)
	_briefing_page.confirmed.connect(func() -> void: site_chosen.emit(index))
	briefing_changed.emit()


func _trophies(profile: Dictionary) -> void:
	if not _trophy_detail.is_empty():
		_trophy_page(profile)
		return
	var earned_count := 0
	var featured: Dictionary = {}
	for medal: Dictionary in Progress.MEDALS:
		if profile.earned.has(medal.id):
			earned_count += 1
			if featured.is_empty() or TIER_RANK[medal.tier] >= TIER_RANK[featured.tier]:
				featured = medal
	if featured.is_empty():
		featured = Progress.MEDALS[0]
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#5A93C8", 18))
	_list.add_child(plate)
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation", 16)
	plate.add_child(summary)
	var emblem := _texture(ART[featured.tier], Vector2(190, 190))
	emblem.modulate = Color.WHITE if profile.earned.has(featured.id) else Color("#929699")
	summary.add_child(emblem)
	var copy := _copy(summary)
	_label(copy, featured.name, 38, TIER_TINT[featured.tier]).theme_type_variation = &"Display"
	_label(copy, "%s   ·   %s" % [featured.tier, featured.detail], 23, Color("#c0cbd1"))
	var bar := ProgressBar.new()
	bar.max_value = maxi(int(featured.goal), 1)
	bar.value = mini(int(profile[featured.metric]), int(featured.goal))
	bar.show_percentage = false
	bar.custom_minimum_size.y = 18
	copy.add_child(bar)
	_label(copy, "%d of %d trophies earned" % [earned_count, Progress.MEDALS.size()], 22, Color("#f2d08a"))
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 8)
	filters.add_theme_constant_override("v_separation", 8)
	_list.add_child(filters)
	for tier in ["", "Bronze", "Silver", "Gold", "Platinum", "Legendary"]:
		var chip := _button(filters, "All trophies" if tier.is_empty() else tier,
			_open_trophy_tier.bind(tier), tier == _trophy_tier)
		chip.custom_minimum_size.y = 76
		chip.add_theme_font_size_override("font_size", 22)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_list.add_child(grid)
	var shown := 0
	for medal: Dictionary in Progress.MEDALS:
		if not _trophy_tier.is_empty() and medal.tier != _trophy_tier:
			continue
		shown += 1
		_trophy_card(grid, medal, profile)
	if shown == 0:
		_label(_list, "No trophies in this tier yet.", 26, Color("#97a8b5"))


func _open_trophy_tier(tier: String) -> void:
	_trophy_tier = tier
	_draw_tab(1)


func _open_trophy(id: String) -> void:
	_trophy_detail = id
	_draw_tab(1)


func _close_trophy() -> void:
	_trophy_detail = ""
	_draw_tab(1)


func _trophy_card(parent: Control, medal: Dictionary, profile: Dictionary) -> void:
	var earned: String = profile.earned.get(medal.id, "")
	var card := Button.new()
	card.custom_minimum_size = Vector2(0, 222)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var plaque := StyleBoxFlat.new()
	plaque.bg_color = Color("#1B3A5CE6")
	plaque.border_color = Color(TIER_TINT[medal.tier], 0.55)
	plaque.set_border_width_all(1)
	plaque.border_width_left = 5
	plaque.set_corner_radius_all(14)
	plaque.content_margin_left = 16
	plaque.content_margin_right = 12
	plaque.content_margin_top = 10
	plaque.content_margin_bottom = 10
	card.add_theme_stylebox_override("normal", plaque)
	var hot: StyleBoxFlat = plaque.duplicate()
	hot.bg_color = Color("#24486EF2")
	hot.border_color = Color(TIER_TINT[medal.tier], 0.9)
	card.add_theme_stylebox_override("hover", hot)
	card.add_theme_stylebox_override("pressed", hot)
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 20
	box.offset_right = -12
	box.offset_top = 18
	box.offset_bottom = -10
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var emblem := _texture(ART[medal.tier], Vector2(118, 118))
	emblem.modulate = Color.WHITE if not earned.is_empty() else Color("#929699")
	top.add_child(emblem)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(copy)
	_label(copy, medal.name, 33, TIER_TINT[medal.tier]).theme_type_variation = &"Display"
	_label(copy, medal.tier, 24, TIER_TINT[medal.tier]).theme_type_variation = &"Stats"
	var current := mini(int(profile[medal.metric]), int(medal.goal))
	var bar := ProgressBar.new()
	bar.max_value = maxi(int(medal.goal), 1)
	bar.value = current
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	box.add_child(bar)
	_label(box, ("Earned " + earned) if not earned.is_empty() else "%d / %d" % [current, medal.goal], 24,
		Color("#8fd8b0") if not earned.is_empty() else Color("#c0cbd1"))
	# Let taps anywhere on the card reach the button itself.
	for child in box.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.pressed.connect(_open_trophy.bind(medal.id))


func _trophy_page(profile: Dictionary) -> void:
	var medal: Dictionary = {}
	for item: Dictionary in Progress.MEDALS:
		if item.id == _trophy_detail:
			medal = item
	if medal.is_empty():
		_trophy_detail = ""
		return
	var earned: String = profile.earned.get(medal.id, "")
	var tint: Color = TIER_TINT[medal.tier]
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#" + tint.to_html(false), 22))
	_list.add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	plate.add_child(column)
	var emblem := _texture(ART[medal.tier], Vector2(132, 132))
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	emblem.modulate = Color.WHITE if not earned.is_empty() else Color("#929699")
	column.add_child(emblem)
	var title := _label(column, medal.name, 46, tint)
	title.theme_type_variation = &"Display"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tier := _label(column, "%s trophy" % medal.tier, 24, tint)
	tier.theme_type_variation = &"Stats"
	tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var detail := _label(column, medal.detail, 26)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var current := mini(int(profile[medal.metric]), int(medal.goal))
	var bar := ProgressBar.new()
	bar.max_value = maxi(int(medal.goal), 1)
	bar.value = current
	bar.show_percentage = false
	bar.custom_minimum_size.y = 18
	column.add_child(bar)
	var state := _label(column, ("%d / %d   ·   Earned %s" % [current, medal.goal, earned])
		if not earned.is_empty() else "%d / %d   ·   Locked" % [current, medal.goal], 24,
		Color("#8fd8b0") if not earned.is_empty() else Color("#c0cbd1"))
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(_list, "Back to trophy room", _close_trophy, true)


func _career(profile: Dictionary) -> void:
	var xp := int(profile.xp)
	var next := 0
	for threshold: int in Progress.RANK_XP:
		if threshold > xp:
			next = threshold
			break
	# Rank header card.
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#5A93C8", 18))
	_list.add_child(plate)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	plate.add_child(head)
	_label(head, Progress.rank(xp), 46, Color("#ffd43b")).theme_type_variation = &"Display"
	_label(head, "%d XP%s" % [xp, "   ·   %d to %s" % [next - xp, Progress.rank(next)] if next > 0
		else "   ·   top rank"], 24, Color("#c0cbd1"))
	var rank := ProgressBar.new()
	rank.max_value = float(next if next > 0 else maxi(xp, 1))
	rank.value = xp
	rank.show_percentage = false
	rank.custom_minimum_size.y = 16
	head.add_child(rank)

	_section("Career record")
	var tiles := GridContainer.new()
	tiles.columns = 2
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_theme_constant_override("v_separation", 10)
	_list.add_child(tiles)
	for item in [["Contracts", int(profile.clears)], ["Perfect", int(profile.perfect_sites)],
			["King's Marks", int(profile.get("marks", 0))], ["Full clears", int(profile.get("full_clears", 0))],
			["Perfect hits", int(profile.get("perfect_hits", 0))], ["Coins", _save.coins()]]:
		_stat_tile(tiles, item[0], int(item[1]))

	_section("District progression")
	for district in ["Residential", "Commercial", "Industrial"]:
		var sites := Catalog.ORDER.filter(func(i: int) -> bool: return Catalog.SPECS[i].district == district)
		var stars := 0
		for index: int in sites:
			stars += _save.best(Catalog.SPECS[index].id)
		var line := HBoxContainer.new()
		_list.add_child(line)
		var district_label := _label(line, "%s   ·   %d / %d stars" % [district, stars, sites.size()*3], 31)
		district_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_button(line, "View jobs", _open_district.bind(district))
		var road := preload("res://scripts/ui/district_road.gd").new()
		_list.add_child(road)
		road.build(sites, _save, show_briefing)

	var effective := DailyJob.effective_date(profile)
	var pick := DailyJob.pick(effective, DailyJob.eligible_sites(_save.best_all()))
	if not pick.is_empty():
		_section("Today's Job")
		var daily := _copy(_row())
		_label(daily, Catalog.SPECS[int(pick.site)].title, 32, Color("#ffd43b")).theme_type_variation = &"Display"
		_label(daily, "%s   ·   +%d coins" % [DailyJob.modifier_label(str(pick.modifier)), DailyJob.BONUS], 24, Color("#65c993"))
		if str(profile.get("daily", {}).get("last", "")) == effective:
			_label(daily, "Completed today", 22, Color("#8fd8b0"))
		else:
			_button(daily, "Open briefing", show_briefing.bind(int(pick.site)), true)

	_section("Milestones")
	var remaining := 0
	for medal: Dictionary in Progress.MEDALS:
		if profile.earned.has(medal.id):
			continue
		var row := _copy(_row())
		_label(row, medal.name, 28, TIER_TINT[medal.tier]).theme_type_variation = &"Display"
		var current := mini(int(profile[medal.metric]), int(medal.goal))
		_label(row, "%s   ·   %d / %d" % [medal.detail, current, medal.goal], 21, Color("#c0cbd1"))
		var bar := ProgressBar.new()
		bar.max_value = maxi(int(medal.goal), 1)
		bar.value = current
		bar.show_percentage = false
		bar.custom_minimum_size.y = 10
		row.add_child(bar)
		remaining += 1
		if remaining == 3:
			break
	if remaining == 0:
		_label(_list, "Every milestone earned. The cabinet is full.", 26, Color("#8fd8b0"))
	_button(_list, "Open garage", _draw_tab.bind(3))


func _stat_tile(parent: Control, title: String, value: int) -> void:
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#5A93C8", 12))
	parent.add_child(plate)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.add_child(copy)
	_label(copy, str(value), 38, Color("#ffd43b")).theme_type_variation = &"Stats"
	_label(copy, title, 21, Color("#a9b8c3"))


func _store(profile: Dictionary, message := "") -> void:
	_section("Workshop")
	var status := _label(_list, message if message else "Spend earned coins  ·  Keep every upgrade", 31, Color("#71ffc2"))
	if not message.is_empty() and not preferences.reduced:
		status.modulate.a = 0.35
		create_tween().tween_property(status, "modulate:a", 1.0, 0.22)
	_store_preview = SitePreview.new()
	_list.add_child(_store_preview)
	_store_preview.present_machine(false)
	_store_preview.set_finish(false, true)
	_fit_store_preview()
	_section("Equipment")
	for id: String in Shop.ITEMS:
		var item: Dictionary = Shop.ITEMS[id]
		var tier := _save.tier(id)
		var price := Shop.price(id, tier)
		var row := _row()
		row.add_child(preload("res://scripts/ui/workshop_badge.gd").new(id))
		var copy := _copy(row)
		_label(copy, item.title, 36, Color("#ffd43b")).theme_type_variation = &"Display"
		var effect := "%s   ·   Tier %d   ·   %s +%d%%" % [item.machine, tier, item.stat, tier * int(item.step)]
		if tier == 0:
			effect = "%s   ·   %s" % [item.machine, item.stat]
		if id == "overtime":
			effect = "Timed jobs   ·   +5 seconds every run. Mastery time stays the same."
		elif id == "coast":
			effect = "Teal enamel with a sand wave stripe. Cosmetic only."
		elif price > 0:
			effect += ("   â†’   +%d%%" if tier else " +%d%%") % [(tier+1)*int(item.step)]
		_label(copy, effect, 26)
		var available := int(profile.xp) >= int(item.xp)
		if not available:
			_label(copy, "Unlock at %d XP" % item.xp, 24, Color("#97ddff"))
		elif price > _save.coins():
			_label(copy, "Earn %d more coins" % (price - _save.coins()), 24, Color("#ffca81"))
		var review := _button(row, "Owned" if price < 0 else "%d coins" % price, _review.bind(id, tier), price > 0)
		review.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		review.custom_minimum_size = Vector2(200, 110)
		review.disabled = price < 0 or not available or price > _save.coins()
		if id == "coast":
			_button(copy, "Preview finish", _review.bind(id, tier))
	_button(_list, "Manage equipment", _draw_tab.bind(3))


func _review(id: String, tier: int) -> void:
	_reset_list()
	var item: Dictionary = Shop.ITEMS[id]
	var price := Shop.price(id, tier)
	_label(_list, item.title, 48, Color("#ffda65")).theme_type_variation = &"Display"
	var preview := SitePreview.new()
	preview.custom_minimum_size.y = 610 if _panel_size.y > 1560 else 355
	_list.add_child(preview)
	preview.present_machine(false, id == "return", id == "lift")
	if id == "coast":
		preview.set_finish(false, true)
	var effect := "%s   ·   %s   +%d%% to +%d%%" % [item.machine, item.stat, tier * int(item.step), (tier+1)*int(item.step)]
	if tier == 0:
		effect = "%s   ·   Tier 1   ·   %s +%d%%" % [item.machine, item.stat, item.step]
	if id == "coast":
		effect = "Coastal Works   ·   Select your finish in the Garage."
	elif id == "overtime":
		effect = "Five extra seconds on every timed job. Mastery deadlines stay the same."
	_label(_list, effect, 31)
	if price > 0 and price <= _save.coins() and int(_save.career().xp) >= int(item.xp):
		_label(_list, "Permanent purchase   ·   Balance after purchase   %d coins" % (_save.coins()-price), 27)
		_offer_id = id
		_offer_tier = tier
		var buy := _button(_list, "Confirm   ·   %d coins" % price, _buy.bind(id, tier), true)
		buy.grab_focus()
	_button(_list, "Back to store", _draw_tab.bind(5))


func _buy(id: String, tier: int) -> void:
	if _offer_id != id or _offer_tier != tier:
		return
	_offer_id = ""
	var success := _save.purchase(id, tier)
	var message := _save.error
	if success:
		message = "%s unlocked   ·   %d coins left" % [Shop.ITEMS[id].title, _save.coins()]
		if id == "coast":
			preferences.coastal = true
			preferences.save_settings()
	_reset_list()
	var profile := _save.career()
	_summary.text = "%s   /   %d XP   /   %d coins" % [Progress.rank(int(profile.xp)), int(profile.xp), _save.coins()]
	if not success:
		_store(profile, message)
		return
	# Keep follow-up taps away from purchasable items until the player leaves the receipt.
	var badge := preload("res://scripts/ui/workshop_badge.gd").new(id)
	_list.add_child(badge)
	_label(_list, "Upgrade saved", 48, Color("#71ffc2")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(_list, message, 32).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(_list, "Spent %d coins   ·   Available on your next contract" % Shop.price(id, tier), 26).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(_list, "Manage equipment", _draw_tab.bind(3), true)
	_button(_list, "Back to store", _draw_tab.bind(5)).grab_focus()
	if not preferences.reduced:
		badge.modulate.a = 0.2
		create_tween().tween_property(badge, "modulate:a", 1.0, 0.25)


func _garage(profile: Dictionary) -> void:
	var xp := int(profile.xp)
	var available := xp >= Progress.EXCAVATOR_XP
	var selected := available and preferences.excavator
	var dozing := xp >= Progress.DOZER_XP and preferences.bulldozer
	var coastal := preferences.coastal and _save.tier("coast") > 0
	var machine := SitePreview.new()
	machine.custom_minimum_size.y = 530
	_list.add_child(machine)
	var equipped := "Bulldozer" if dozing else ("Excavator" if selected else "Crane")
	var shown := _inspection if _garage_view == 0 and not _inspection.is_empty() else equipped
	_shown_machine = shown
	machine.present_machine(xp >= Progress.PAINT_XP and preferences.foundry_gold, shown == "Excavator", shown == "Bulldozer")
	if xp >= Progress.HAZARD_XP and preferences.hazard:
		machine.set_finish(false, false, true)
	elif coastal:
		machine.set_finish(false, true)
	var caption := _label(_list, ("Crawler crane" if shown == "Crane" else shown) + ("   ·   Preview" if shown != equipped else ""), 40, Color("#ffd43b"))
	caption.theme_type_variation = &"Display"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var views := HBoxContainer.new()
	views.add_theme_constant_override("separation", 10)
	_list.add_child(views)
	var names := ["Machinery", "Skins", "Upgrades"]
	for index in range(names.size()):
		_button(views, names[index], _open_garage.bind(index), index == _garage_view).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match _garage_view:
		0: _garage_machines(xp, available, selected, dozing)
		1: _garage_finishes(xp, coastal, machine)
		2: _garage_upgrades()


func _open_garage(view: int) -> void:
	_garage_view = view
	_draw_tab(3)


func _garage_machines(xp: int, available: bool, selected: bool, dozing: bool) -> void:
	var cards := GridContainer.new()
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 8)
	_list.add_child(cards)
	var arm_sites := Catalog.SPECS.filter(func(s) -> bool: return s.allows_excavator).size()
	var dozer_sites := Catalog.SPECS.filter(func(s) -> bool: return s.collection_bay.has_area()).size()
	_machine_card(cards, "Crane", "%d sites" % Catalog.SPECS.size(), "Ready", Color("#ffd43b"))
	_machine_card(cards, "Excavator", "%d sites" % arm_sites,
		"Ready" if available else "%d XP" % Progress.EXCAVATOR_XP,
		Color("#ffd43b") if available else Color("#8a97a1"))
	_machine_card(cards, "Bulldozer", "%d sites" % dozer_sites,
		"Ready" if xp >= Progress.DOZER_XP else "%d XP" % Progress.DOZER_XP,
		Color("#ffd43b") if xp >= Progress.DOZER_XP else Color("#8a97a1"))
	var picker := _option(_list, "Use excavator on compatible contracts", selected, func(value: bool) -> void:
		preferences.excavator = value
		_inspection = "Excavator" if value else ""
		_draw_tab.call_deferred(3))
	picker.disabled = not available
	_label(_list, "%d excavator-compatible contracts" % arm_sites if available else
		"Earn %d XP to unlock the excavator" % Progress.EXCAVATOR_XP, 24, Color("#97a8b5"))
	var blade := _option(_list, "Use bulldozer for debris clearing", dozing, func(value: bool) -> void:
		preferences.bulldozer = value
		_inspection = "Bulldozer" if value else ""
		_draw_tab.call_deferred(3))
	blade.disabled = xp < Progress.DOZER_XP
	_label(_list, "%d contracts with a push bay" % dozer_sites if not blade.disabled else
		"Earn %d XP to unlock the bulldozer" % Progress.DOZER_XP, 24, Color("#97a8b5"))
	var tools := _copy(_row())
	var hoist := _option(tools, "Precision Hoist", xp >= Progress.HOIST_XP and preferences.precision_hoist,
		func(value: bool) -> void: preferences.precision_hoist = value)
	hoist.disabled = xp < Progress.HOIST_XP
	_label(tools, "Faster cable adjustment  ·  %d XP" % Progress.HOIST_XP, 22, Color("#bac9ca"))


func _machine_card(parent: Control, title: String, detail: String, state: String, tint: Color) -> void:
	var plate := Button.new()
	plate.name = title + "Preview"
	plate.tooltip_text = "Inspect " + title.to_lower()
	plate.custom_minimum_size = Vector2(0, 264)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Foundry.style(plate, false, title == _shown_machine)
	parent.add_child(plate)
	var copy := VBoxContainer.new()
	plate.add_child(copy)
	copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := _texture(FLEET[title], Vector2(0, 148))
	copy.add_child(art)
	var name_label := _label(copy, title, 34, Color("#fff5df"))
	name_label.theme_type_variation = &"Display"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var info := _label(copy, detail + "   ·   " + state, 24, tint)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.pressed.connect(func() -> void:
		_inspection = title
		_draw_tab.call_deferred(3))


func _garage_finishes(xp: int, coastal: bool, machine: SitePreview) -> void:
	# One finish at a time: turning one on clears the others, so the preview
	# and the live site always agree on what is painted.
	var finish := _copy(_row())
	var paint := _option(finish, "Foundry Gold", xp >= Progress.PAINT_XP and preferences.foundry_gold,
		func(value: bool) -> void:
			preferences.foundry_gold = value
			if value:
				preferences.hazard = false
				preferences.coastal = false
			machine.set_finish(value, false, false))
	paint.disabled = coastal or xp < Progress.PAINT_XP
	_label(finish, "Polished gold body finish  ·  %d XP" % Progress.PAINT_XP, 22, Color("#bac9ca"))
	var hazard_row := _copy(_row())
	var hazard := _option(hazard_row, "Hazard Stripe", xp >= Progress.HAZARD_XP and preferences.hazard,
		func(value: bool) -> void:
			preferences.hazard = value
			if value:
				preferences.foundry_gold = false
				preferences.coastal = false
			machine.set_finish(false, false, value))
	hazard.disabled = coastal or xp < Progress.HAZARD_XP
	_label(hazard_row, "Safety orange and charcoal warning bands  ·  %d XP" % Progress.HAZARD_XP, 22, Color("#bac9ca"))
	if _save.tier("coast") > 0:
		_option(_list, "Coastal Works finish", coastal, func(value: bool) -> void:
			preferences.coastal = value
			if value:
				preferences.hazard = false
				preferences.foundry_gold = false
			_draw_tab.call_deferred(3))
	else:
		_label(_list, "Coastal Works finish unlocks in the Store.", 24, Color("#97a8b5"))


func _garage_upgrades() -> void:
	if _save.tier("winch") + _save.tier("lift") + _save.tier("return") > 0:
		_option(_list, "Use purchased handling upgrades", preferences.tuned,
			func(value: bool) -> void: preferences.tuned = value)
	else:
		_label(_list, "Handling upgrades are available in the Store.", 24, Color("#97a8b5"))
	if _save.tier("overtime") > 0:
		_option(_list, "Extra shift   ·   +5s on timed jobs", preferences.overtime,
			func(value: bool) -> void: preferences.overtime = value)
	else:
		_label(_list, "Extra shift is available in the Store.", 24, Color("#97a8b5"))
	_button(_list, "Store   ·   Upgrade equipment", _draw_tab.bind(5), true)


func _choice(title: String, items: Array[String], selected: int, change: Callable) -> void:
	var row := _row()
	_label(row, title, 29).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(300, 104)
	pick.add_theme_font_size_override("font_size", 28)
	row.add_child(pick)
	for item in items:
		pick.add_item(item)
	pick.get_popup().add_theme_font_size_override("font_size", 28)
	pick.select(selected)
	pick.item_selected.connect(func(index: int) -> void:
		change.call(index)
		preferences.save_settings()
		settings_changed.emit())


func _settings() -> void:
	var views := HBoxContainer.new()
	views.add_theme_constant_override("separation", 8)
	_list.add_child(views)
	var names := ["Overview", "Audio", "Feedback", "Controls", "General"]
	for index in range(names.size()):
		var chip := _button(views, names[index], _open_settings.bind(index), index == _settings_view)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size.y = 96
		chip.add_theme_font_size_override("font_size", 26)
	match _settings_view:
		1: _settings_audio()
		2: _settings_feedback()
		3: _settings_controls()
		4: _settings_general()
		_:
			_settings_display()
			_settings_audio()
			_settings_feedback()


func _open_settings(view: int) -> void:
	_settings_view = view
	_draw_tab(4)


func _settings_display() -> void:
	_section("Display")
	# Fixtures rely on these two being the first OptionButtons on the page.
	_choice("Graphics", ["Automatic", "Low", "Medium"], preferences.quality,
		func(index: int) -> void: preferences.quality = index as Preferences.Quality)
	_choice("Frame limit", ["By graphics", "30 FPS", "60 FPS"], preferences.frame_limit,
		func(index: int) -> void: preferences.frame_limit = index)
	_label(_list, "Automatic uses Low on devices up to 4 GB. Low targets 30 FPS with lighter effects and no sun shadows. Medium targets 60 FPS.", 24, Color("#97a8b5"))
	_setting_option("Larger objectives and stronger controls", preferences.large_hud,
		func(value: bool) -> void: preferences.large_hud = value)


func _settings_audio() -> void:
	_section("Audio")
	_setting_option("Master audio", preferences.audio, func(value: bool) -> void: preferences.audio = value)
	_setting_option("Music", preferences.music, func(value: bool) -> void: preferences.music = value)
	_volume("Music volume", preferences.music_volume, func(value: float) -> void: preferences.music_volume = value)
	_setting_option("Sound effects", preferences.sound_effects, func(value: bool) -> void: preferences.sound_effects = value)
	_volume("Sound effects volume", preferences.sfx_volume, func(value: float) -> void: preferences.sfx_volume = value)
	_button(_list, "Test sound", _test_sound)


func _settings_feedback() -> void:
	_section("Feedback")
	_setting_option("Reduce motion", preferences.reduced, func(value: bool) -> void: preferences.reduced = value)
	_choice("Vibration", ["Off", "Low", "Standard"], preferences.haptic_intensity,
		func(index: int) -> void: preferences.set_vibration_level(index))
	_setting_option("Camera shake", preferences.camera_shake, func(value: bool) -> void: preferences.camera_shake = value)


func _settings_controls() -> void:
	_section("Controls")
	_setting_option("Left-handed layout", preferences.left_handed,
		func(value: bool) -> void: preferences.left_handed = value)
	var sliders := GestureSettings.new()
	_list.add_child(sliders)
	if is_instance_valid(pause_controls):
		var current := pause_controls.values()
		sliders.set_values(current.x, current.y)
	sliders.show()
	sliders.changed.connect(func(control: float, camera: float) -> void:
		if is_instance_valid(pause_controls):
			pause_controls.set_values(control, camera))
	sliders.tree_exiting.connect(sliders.save)
	if OS.has_feature("mobile"):
		var display := _row()
		var title_label := _label(display, "Screen orientation", 25)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var picker := OptionButton.new()
		picker.custom_minimum_size = Vector2(260, 92)
		picker.add_theme_font_size_override("font_size", 25)
		for choice in ["Follow device", "Portrait", "Landscape", "Reverse landscape"]:
			picker.add_item(choice)
		display.add_child(picker)
		picker.get_popup().add_theme_font_size_override("font_size", 25)
		picker.select(preferences.orientation)
		picker.item_selected.connect(preferences.set_orientation)


func _settings_general() -> void:
	_section("General")
	var about := _copy(_row())
	_label(about, "Demolition King", 30, Color("#ffd43b")).theme_type_variation = &"Display"
	_label(about, "Error302 Studios   ·   %s" % ProjectSettings.get_setting("application/config/version"), 22, Color("#c0cbd1"))
	_label(about, "Your career and settings stay on this device. No account, no personal data, no network required.", 21, Color("#a9b8c3"))
	_button(_list, "Reset settings", _reset_settings)
	_label(_list, "Restores display, audio, feedback and control settings. Career progress is untouched.", 21, Color("#8a97a1"))


func _reset_settings() -> void:
	preferences.quality = Preferences.Quality.AUTO
	preferences.frame_limit = 0
	preferences.large_hud = false
	preferences.reduced = false
	preferences.set_vibration_level(0)
	preferences.audio = true
	preferences.music = true
	preferences.sound_effects = true
	preferences.music_volume = 1.0
	preferences.sfx_volume = 1.0
	preferences.camera_shake = true
	preferences.left_handed = false
	preferences.save_settings()
	settings_changed.emit()
	_draw_tab(4)


## Gold section rule shared by the hub pages.
func _section(title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_list.add_child(row)
	var label := Label.new()
	label.text = title.to_upper()
	label.theme_type_variation = &"Stats"
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color("#14223a"))
	label.add_theme_stylebox_override("normal", Foundry.frame(Foundry.GOLD))
	label.text = "   " + label.text + "     "
	row.add_child(label)
	var rule := ColorRect.new()
	rule.color = Color("#3E6E9E")
	rule.custom_minimum_size = Vector2(0, 2)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rule)


func _volume(title: String, value: float, apply: Callable) -> void:
	var row := _row()
	var copy := _copy(row)
	_label(copy, title, 29)
	var readout := _label(copy, "%d%%" % roundi(value * 100.0), 24, Color("#b9c6ce"))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(260, 72)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	slider.value_changed.connect(func(level: float) -> void:
		readout.text = "%d%%" % roundi(level * 100.0)
		apply.call(level)
		preferences.save_settings()
		settings_changed.emit())


func _test_sound() -> void:
	if not is_instance_valid(_test_player):
		_test_player = AudioStreamPlayer.new()
		_test_player.stream = preload("res://assets/audio/lib_ui_confirm.wav")
		_test_player.bus = &"Interface"
		add_child(_test_player)
	_test_player.play()


func _option(row: BoxContainer, title: String, enabled: bool, apply: Callable) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.button_pressed = enabled
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.add_theme_font_size_override("font_size", 31)
	toggle.custom_minimum_size.y = 110
	row.add_child(toggle)
	toggle.toggled.connect(func(value: bool) -> void:
		apply.call(value)
		preferences.save_settings()
		settings_changed.emit())
	return toggle


## Settings toggles sit on their own surface card instead of bare list rows.
func _setting_option(title: String, enabled: bool, apply: Callable) -> CheckButton:
	return _option(_copy(_row()), title, enabled, apply)


func _button(parent: Control, title: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = title
	Foundry.style(button, primary)
	button.custom_minimum_size.y = 110
	button.add_theme_font_size_override("font_size", 29)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	button.pressed.connect(action)
	return button


func _row() -> HBoxContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _surface("#1B3A5C", "#5A93C8", 15))
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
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
	if parent is VBoxContainer:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	style.bg_color = Color("#24486E") if bg == "#1B3A5C" else Color(bg)
	style.border_color = Color("#7FB8E0") if edge == "#5A93C8" else Color(edge)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

