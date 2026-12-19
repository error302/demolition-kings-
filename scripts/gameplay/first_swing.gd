extends Node3D

const Graybox := preload("res://scripts/gameplay/graybox.gd")
const Crane := preload("res://scripts/machines/crane.gd")
const TargetWall := preload("res://scripts/destruction/target_wall.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const ImpactEffects := preload("res://scripts/gameplay/impact_effects.gd")
const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")
const CollapseMetrics := preload("res://scripts/gameplay/collapse_metrics.gd")
const ContractAttempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const ContractRules := preload("res://scripts/gameplay/contract_rules.gd")
const Shop := preload("res://scripts/gameplay/workshop.gd")
const ContractSave := preload("res://scripts/gameplay/contract_save.gd")
const DailyJob := preload("res://scripts/gameplay/daily_job.gd")
const ContractResult := preload("res://scripts/ui/contract_result.gd")
const CareerBoard := preload("res://scripts/ui/career_board.gd")
const CareerProgress := preload("res://scripts/gameplay/career_progress.gd")
const MedalBanner := preload("res://scripts/ui/medal_banner.gd")
const CameraGestures := preload("res://scripts/gameplay/camera_gestures.gd")
const GestureSettings := preload("res://scripts/ui/gesture_settings.gd")
const GESTURE_CUE := preload("res://assets/audio/crane_gesture.wav")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Materials := preload("res://scripts/gameplay/site_materials.gd")
const SKY := preload("res://assets/environment/daylight_sky.tres")
const BAY := preload("res://assets/models/environment/reclamation.glb")
const STREET := preload("res://assets/models/environment/worksite_street.glb")
const MENU := "res://scenes/ui/main_menu.tscn"

@export var site := 0
@export var brief_on_open := false
@export var open_view := "home"
@export var exit_to_menu := false
var _restricted_breach := false
var _reported_protection := false
var _last_clock_second := -1

@onready var crane: Crane = $Crane
@onready var wall: TargetWall = $TargetWall

var _readout: Label
var _hint: Label
var _restart_pending := false
var _touch: TouchControls
var _pause: Button
var _reset: Button
var _next: Button
var _end: Button
var _career_button: Button
var _backdrop: ColorRect
var _board: CareerBoard
var _banner: MedalBanner
var _board_was_paused := false
var _chain_tier := 0
var _combo := 0
var _best_combo := 0
var _latest_hit := 0
var _perfect_swing := -1
var _massive_at := 0
var _brace_shown: Dictionary = {}
var _unannounced: Dictionary = {}
var _diagnostics: Label
var _wallet: Label
var _pause_notice: Label
var _result: ContractResult
var _attempt := ContractAttempt.new()
var _career := ContractSave.new()
var _ads := preload("res://scripts/gameplay/ad_service.gd").new(_career)
var _bonus_attempt := 0
var _result_saved := false
var _camera_focus := Vector3(0, 1.65, 0.7)
var _camera_offset: Vector3
var _scenery: Node3D
var _camera_gestures := CameraGestures.new()
var _mobile := false
var _mouse_play := OS.has_feature("pc") and "--mouse-play" in OS.get_cmdline_user_args()
var _header: VBoxContainer
var _objectives: PanelContainer
var _objective_width := 585.0
var _progress_bar: ProgressBar
var _progress_motion: Tween
var _limits: Label
var _coach: Label
var _coach_motion: Tween
var _result_scrim: ColorRect
var _showcase: Tween
var _flash: ColorRect
var _pause_sheet: PanelContainer
var _pause_actions: VBoxContainer
var _pause_scrim: ColorRect
var _settings: GestureSettings
var _pause_shake: CheckButton
var _pause_reduced: CheckButton
var _gesture_voice: AudioStreamPlayer3D
var _last_display := ""
var _safe_area_timer := 0.0
var _metrics := CollapseMetrics.new()
var _ambience: SoundLibrary
var _effects: ImpactEffects
var _tnt: Node3D
var _tnt_button: Button
var _tnt_left := 0
var _tnt_aim := 0.0


func _enter_tree() -> void:
	$TargetWall.layout = site


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	crane.process_mode = Node.PROCESS_MODE_PAUSABLE
	wall.process_mode = Node.PROCESS_MODE_PAUSABLE
	var spec := Catalog.SPECS[site]
	$Environment.environment.background_mode = Environment.BG_SKY
	if spec.id == "first_swing":
		$Environment.environment = $Environment.environment.duplicate()
		Materials.orchard_light($Sun, $Environment.environment)
	$Environment.environment.sky = SKY
	$Site.add_child(STREET.instantiate())
	Materials.valley($Site)
	Materials.dress($Site)
	$Site.add_child(BAY.instantiate())
	if spec.scenery:
		_scenery = spec.scenery.instantiate()
		$Site.add_child(_scenery)
	$Camera.position += spec.camera_offset
	_camera_focus = spec.camera_focus
	Graybox.mark_restricted($Site, spec.restricted, Crane.BASE.z)
	Graybox.mark_clearance($Site, spec.clearance_zone)
	if spec.recovery_zone.has_area():
		Graybox.mark_recovery($Site, spec.recovery_zone)
	_camera_offset = ($Camera.position - _camera_focus) * 0.77
	_camera_gestures.place($Camera, _camera_focus, _camera_offset, 0.0)
	var ground := _site_box(Vector3(0, -0.25, 0), Vector3(12, 0.5, 14), spec.ground)
	if ground:
		ground.material_override = Materials.ground(spec.ground)
	for side: float in [-1.0, 1.0]:
		_site_box(Vector3(side * 5.9, 0.17, 0), Vector3(0.2, 0.34, 14), Color.TRANSPARENT)
		_site_box(Vector3(0, 0.17, side * 6.9), Vector3(12, 0.34, 0.2), Color.TRANSPARENT)
	var overlay := Control.new()
	$HUD.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.process_mode = Node.PROCESS_MODE_ALWAYS
	_mobile = OS.has_feature("mobile")
	_objectives = PanelContainer.new()
	_objectives.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_objectives)
	var hud_style := StyleBoxFlat.new()
	hud_style.bg_color = Color("#1B3A5CE0")
	hud_style.border_color = Color("#7FB8E0")
	hud_style.set_border_width_all(1)
	hud_style.set_corner_radius_all(12)
	hud_style.content_margin_left = 14
	hud_style.content_margin_right = 14
	hud_style.content_margin_top = 10
	hud_style.content_margin_bottom = 10
	_objectives.add_theme_stylebox_override("panel", hud_style)
	_objectives.minimum_size_changed.connect(_fit_objectives, CONNECT_DEFERRED)
	_header = VBoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_theme_constant_override("separation", 7)
	_objectives.add_child(_header)
	_readout = _label(_header, "", 40)
	_readout.theme_type_variation = &"Display"
	_readout.add_theme_color_override("font_color", Color("#f2efe6"))
	_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress_bar = ProgressBar.new()
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size.y = 9
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(_progress_bar)
	var instruction: String = spec.tutorial
	if not _mobile:
		if spec.id == "first_swing":
			instruction = instruction.replace("Swipe up", "Drag up" if _mouse_play else "Hold and release Space")
		instruction += "\nSpace swing   IJKL drive   A/D aim   Q/E height"
	_hint = _label(_header, instruction, 27)
	_hint.add_theme_color_override("font_color", Color("#d8dbd5"))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wallet = _label(_header, "", 25)
	_wallet.hide()
	_pause_notice = _label(_header, "", 25)
	_pause_notice.add_theme_color_override("font_color", Color("#ffc278"))
	_pause_notice.hide()
	_pause = Button.new()
	_pause.text = "Pause"
	_pause.theme_type_variation = &"GameButtonSecondary"
	_pause.add_theme_font_size_override("font_size", 29)
	overlay.add_child(_pause)
	_pause.pressed.connect(func() -> void: _set_paused(not get_tree().paused))
	# TNT: only shown on sites that carry charges.
	_tnt_left = spec.tnt_charges
	_tnt_button = Button.new()
	_tnt_button.text = "TNT  %d" % _tnt_left
	_tnt_button.theme_type_variation = &"GameButtonSpecial"
	_tnt_button.add_theme_font_size_override("font_size", 28)
	_tnt_button.visible = _tnt_left > 0
	overlay.add_child(_tnt_button)
	_tnt_button.pressed.connect(_drop_tnt)
	_limits = _label(overlay, "", 31)
	_limits.theme_type_variation = &"Stats"
	_limits.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_limits.add_theme_color_override("font_color", Color("#f2efe6"))
	_limits.add_theme_color_override("font_outline_color", Color("#182129"))
	_limits.add_theme_constant_override("outline_size", 8)
	# Dark plate behind the counters so they stay readable over bright scenery.
	var limits_plate := StyleBoxFlat.new()
	limits_plate.bg_color = Color("#1B3A5CD9")
	limits_plate.border_color = Color("#7FB8E0")
	limits_plate.set_border_width_all(1)
	limits_plate.set_corner_radius_all(12)
	limits_plate.content_margin_left = 14
	limits_plate.content_margin_right = 14
	limits_plate.content_margin_top = 6
	limits_plate.content_margin_bottom = 6
	_limits.add_theme_stylebox_override("normal", limits_plate)
	_limits.minimum_size_changed.connect(_anchor_tnt_button, CONNECT_DEFERRED)
	_coach = _label(overlay, "", 29)
	_coach.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coach.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coach.add_theme_color_override("font_color", Color("#f2efe6"))
	_coach.add_theme_color_override("font_outline_color", Color("#182129"))
	_coach.add_theme_constant_override("outline_size", 8)
	_coach.hide()
	_pause_scrim = ColorRect.new()
	_pause_scrim.color = Color("#0E1E3399")
	overlay.add_child(_pause_scrim)
	_pause_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_scrim.hide()
	overlay.move_child(_pause, _pause_scrim.get_index() + 1)
	_pause_sheet = PanelContainer.new()
	overlay.add_child(_pause_sheet)
	_pause_sheet.hide()
	_pause_actions = VBoxContainer.new()
	_pause_actions.add_theme_constant_override("separation", 10)
	_pause_sheet.add_child(_pause_actions)
	var pause_title := _label(_pause_actions, "Contract paused", 37)
	pause_title.theme_type_variation = &"Display"
	pause_title.add_theme_color_override("font_color", Color("#ffd43b"))
	if site >= 0 and site < Catalog.SPECS.size():
		var site_line := _label(_pause_actions, Catalog.SPECS[site].title, 23)
		site_line.add_theme_color_override("font_color", Color("#c0cbd1"))
	var resume := Button.new()
	resume.text = "Resume"
	resume.theme_type_variation = &"PrimaryButton"
	resume.add_theme_font_size_override("font_size", 29)
	resume.custom_minimum_size.y = 96
	_pause_actions.add_child(resume)
	resume.pressed.connect(func() -> void: _set_paused(false))
	_reset = Button.new()
	_reset.text = "Retry"
	_reset.add_theme_font_size_override("font_size", 29)
	_pause_actions.add_child(_reset)
	_reset.custom_minimum_size.y = 96
	_reset.hide()
	_reset.pressed.connect(_restart)
	_next = Button.new()
	_next.text = "Next contract"
	_next.add_theme_font_size_override("font_size", 29)
	_pause_actions.add_child(_next)
	_next.custom_minimum_size.y = 96
	_next.hide()
	_next.pressed.connect(_next_site)
	_end = Button.new()
	_end.text = "End attempt"
	_end.add_theme_font_size_override("font_size", 29)
	_pause_actions.add_child(_end)
	_end.custom_minimum_size.y = 96
	_end.hide()
	_end.pressed.connect(_end_attempt)
	_career_button = Button.new()
	_career_button.text = "Career"
	_career_button.theme_type_variation = &"GameButtonSecondary"
	_career_button.add_theme_font_size_override("font_size", 29)
	overlay.add_child(_career_button)
	_career_button.pressed.connect(_open_board)
	_result_scrim = ColorRect.new()
	_result_scrim.color = Color("#121d26bf")
	_result_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(_result_scrim)
	_result_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_scrim.hide()
	# Brief full-screen flash on a big hit / collapse for candy-crush pop.
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.hide()
	overlay.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result = ContractResult.new()
	overlay.add_child(_result)
	overlay.move_child(_career_button, _result.get_index() + 1)
	_result.primary_pressed.connect(_result_primary)
	_result.secondary_pressed.connect(_result_secondary)
	_result.celebration_finished.connect(_announce_unlocks)
	_ads.availability_changed.connect(func(ready: bool) -> void:
		_result.bonus.visible = ready and _result.visible and _career.can_offer(_bonus_attempt))
	_result.bonus.pressed.connect(func() -> void:
		_result.bonus.hide()
		_ads.request_rewarded("result", _bonus_attempt))
	_ads.rewarded.connect(func(_amount: int) -> void: _update_wallet())
	if _mobile or _mouse_play:
		_mount_gestures(overlay)
		_touch.mouse_play = _mouse_play
	_result.preferences.load_settings()
	_backdrop = ColorRect.new()
	_backdrop.color = Color("#101a23ba")
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.hide()
	_board = CareerBoard.new()
	_board.preferences = _result.preferences
	_board.pause_controls = _settings
	_board.return_to_home = brief_on_open
	overlay.add_child(_board)
	_board.closed.connect(_close_board)
	_board.settings_changed.connect(_apply_display)
	_board.site_chosen.connect(_open_site)
	_board.briefing_changed.connect(func() -> void:
		_last_display = ""
		_layout_hud())
	_banner = MedalBanner.new()
	_banner.preferences = _result.preferences
	overlay.add_child(_banner)
	_diagnostics = _label(overlay, "", 24)
	_diagnostics.hide()
	_layout_hud()
	_effects = ImpactEffects.new()
	_effects.process_mode = Node.PROCESS_MODE_PAUSABLE
	_effects.camera = $Camera
	_effects.preferences = _result.preferences
	add_child(_effects)
	_apply_display()
	_ambience = SoundLibrary.new()
	add_child(_ambience)
	_ambience.play_loop("ambience", "lib_loop_ambience_loop.wav", &"Environment", -24.0)
	_ambience.play_loop("music", "lib_loop_music_game.wav", &"Music", -20.0)
	if spec.tnt_charges > 0:
		_tnt = preload("res://scripts/gameplay/tnt_charge.gd").new()
		add_child(_tnt)
		_tnt.detonated.connect(_on_tnt_detonated)
	crane.contact.connect(wall.receive_contact)
	crane.swing_released.connect(_record_swing)
	wall.progress_changed.connect(_update_readout)
	wall.brace_blocked.connect(_on_brace_blocked)
	wall.brace_released.connect(func(_id: StringName) -> void: _update_readout(0))
	wall.piece_detached.connect(_score_feedback)
	wall.material_impact.connect(_effects.play)
	if OS.is_debug_build():
		wall.impact_feedback.connect(_start_metrics)
	if brief_on_open and _career.open():
		_set_controls_visible(false)
		_update_wallet()
		_update_readout(0)
		get_tree().paused = true
		_backdrop.show()
		_board.exit_to_menu = exit_to_menu
		_board.close_label = "Main menu" if exit_to_menu else "Back to site"
		_board.show_career(_career)
		if open_view == "home":
			_board.show_home(site)
		elif open_view == "briefing":
			_board.show_home(site)
			var pending := DailyJob.pending_site
			DailyJob.pending_site = -1
			_board.show_briefing(pending if pending >= 0 else _career.next_uncleared_site(Catalog.ORDER[0]))
		else:
			_board.open_view(open_view)
	else:
		DailyJob.pending_site = -1
		_begin_attempt()


func _update_tnt_aim() -> void:
	if not is_instance_valid(_tnt) or _tnt_left <= 0 or _tnt.is_placed():
		if is_instance_valid(_tnt):
			_tnt.aim_at(null)
		return
	var anchor := wall.piece_under(crane.ball_position())
	if anchor == null:
		_tnt.aim_at(null)
		return
	# Sit the ghost on the front face of the module so it is never buried.
	var face := anchor.global_position + Vector3(0, 0, 0.42)
	_tnt.aim_at(face, Catalog.SPECS[site].tnt_radius)


func _drop_tnt() -> void:
	if not is_instance_valid(_tnt):
		return
	if _tnt.is_placed():
		# Second press lights the fuse. This must run even when no charges
		# remain, because the placed one still has to be detonated.
		if _tnt.light_fuse():
			_tnt_button.disabled = true
			_tnt_button.text = "TNT  armed"
		return
	if _tnt_left <= 0:
		return
	# The charge sticks to the module the crane is lined up with, so driving
	# left or right is how the player chooses where the blast goes.
	var anchor := wall.piece_under(crane.ball_position())
	var point := anchor.global_position + Vector3(0, 0, 0.42) if anchor else crane.ball_position()
	_tnt.place(point)
	_tnt_left -= 1
	_tnt_button.text = "LIGHT FUSE"
	_banner.announce("TNT PLACED", "Press again to light the fuse", 2)


func _on_tnt_detonated(point: Vector3) -> void:
	var spec := Catalog.SPECS[site]
	_tnt_button.disabled = false
	_tnt_button.text = "TNT  %d" % _tnt_left
	_tnt_button.visible = _tnt_left > 0 and not get_tree().paused and not _board.visible
	_effects.major_collapse(point, &"stone")
	_flash_impact(1.0)
	wall.blast(point, spec.tnt_radius, spec.tnt_power)
	_banner.announce("BOOM!", "Charge detonated", 5)


func _record_swing() -> void:
	_attempt.record_swing()
	var limit := Catalog.SPECS[site].swing_limit
	if limit > 0 and _attempt.swings == limit and not ContractSave.sandbox:
		crane.block_swing = true
	_fade_coach()
	_update_readout(wall.detached_count)


func _process(delta: float) -> void:
	_safe_area_timer -= delta
	if _safe_area_timer <= 0.0:
		_safe_area_timer = 0.25
		_layout_hud()
	if _diagnostics.visible:
		_diagnostics.text = crane.physics_readout() + "\n%d active debris · %.2f ms physics" % [
			wall.debris.active_count(), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]
	if get_tree().paused:
		return
	if is_instance_valid(_touch) and _touch.visible:
		_touch.set_height(crane.hoist_fraction())
	_update_tnt_aim()
	var spec := Catalog.SPECS[site]
	var offset := crane.travel_offset()
	if not _restricted_breach and spec.restricted.has_point(Vector2(offset.x, offset.z)):
		_restricted_breach = true
		_update_readout(wall.detached_count)
	if wall.protected_damage and not _reported_protection:
		_reported_protection = true
		_update_readout(wall.detached_count)
	var seconds_left := ceili(maxf(0.0, spec.time_limit + _attempt.extra_seconds - _attempt.elapsed))
	if spec.time_limit > 0.0 and seconds_left != _last_clock_second:
		_last_clock_second = seconds_left
		_update_readout(wall.detached_count)
	var subject := spec.camera_focus + offset * 0.5
	if wall.collecting:
		subject += Vector3(0, -0.78, -1.05)
	_camera_focus = _camera_focus.lerp(subject, 1.0 - exp(-5.5 * delta))
	_camera_gestures.place($Camera, _camera_focus, _camera_offset, delta)
	if OS.is_debug_build():
		_metrics.sample(Catalog.SPECS[site].title.to_upper(), wall)
	if ContractSave.sandbox:
		# Free play never finishes: no limits, no resolution, no settlement.
		if not _attempt.paused:
			_attempt.elapsed += delta
		return
	if wall.collecting and wall.debris.escaped and _attempt.lose_debris():
		_show_result()
		return
	if wall.salvage_damaged and _attempt.fail_salvage():
		_show_result()
		return
	if _attempt.tick(delta, wall.pending_count(), wall.debris.active_count(), wall.direct_hits,
			{"cascade": wall.peak_cascade, "breach": wall.protected_damage or _restricted_breach,
				"recovered": wall.recovered}):
		_show_result()


func _mount_gestures(overlay: Control) -> void:
	_touch = TouchControls.new()
	_touch.hud_buttons.assign([_pause, _career_button])
	overlay.add_child(_touch)
	_touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gesture_voice = AudioStreamPlayer3D.new()
	_gesture_voice.bus = &"Machinery"
	_gesture_voice.stream = GESTURE_CUE
	_gesture_voice.unit_size = 20.0
	_gesture_voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	crane.add_child(_gesture_voice)
	_touch.swung.connect(_swipe_swing)
	_touch.lifted.connect(_swipe_height)
	_touch.driven.connect(_swipe_drive)
	_touch.camera_moved.connect(_camera_gestures.move)
	_touch.camera_finished.connect(func() -> void: _trace_gesture("camera"))
	_touch.reset_requested.connect(func(point: Vector2) -> void: _reset_camera.call_deferred(point))
	_settings = GestureSettings.new()
	_pause_actions.add_child(_settings)
	_pause_shake = _pause_toggle("Camera shake")
	_pause_shake.toggled.connect(func(value: bool) -> void:
		_result.preferences.camera_shake = value
		_result.preferences.save_settings()
		if not value:
			_effects.clear_motion())
	_pause_reduced = _pause_toggle("Reduce motion")
	_pause_reduced.toggled.connect(func(value: bool) -> void:
		_result.preferences.reduced = value
		_result.preferences.save_settings()
		_apply_display())
	var sensitivity := _settings.values()
	_touch.sensitivity = sensitivity.x
	_camera_gestures.sensitivity = sensitivity.y
	_settings.changed.connect(func(control: float, camera: float) -> void:
		_touch.sensitivity = control
		_camera_gestures.sensitivity = camera)


func _pause_toggle(title: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.add_theme_font_size_override("font_size", 29)
	toggle.custom_minimum_size.y = 88
	_pause_actions.add_child(toggle)
	return toggle


func _apply_display() -> void:
	var prefs := _result.preferences
	prefs.apply_graphics(get_viewport())
	$Sun.shadow_enabled = not prefs.low
	_effects.configure(prefs.low)
	_coach.add_theme_font_size_override("font_size", 34 if prefs.large_hud else 29)
	_pause_notice.add_theme_font_size_override("font_size", 30 if prefs.large_hud else 25)
	_hint.add_theme_font_size_override("font_size", 34 if prefs.large_hud else 27)
	_hint.add_theme_color_override("font_color", Color.WHITE if prefs.large_hud else Color("#d8dbd5"))
	_readout.add_theme_font_size_override("font_size", 46 if prefs.large_hud else 40)
	_limits.add_theme_font_size_override("font_size", 35 if prefs.large_hud else 31)
	_progress_bar.custom_minimum_size.y = 16 if prefs.large_hud else 9
	if is_instance_valid(_touch):
		_touch.strong = prefs.large_hud
		_touch.queue_redraw()
	_last_display = ""
	_layout_hud()


func _layout_hud() -> void:
	var physical := Vector2(DisplayServer.window_get_size())
	var portrait := physical.x > 0 and physical.y > physical.x
	var reference := Vector2i(1080, 1600) if portrait else Vector2i(1920, 1080)
	if get_window().content_scale_size != reference:
		get_window().content_scale_size = reference
	var fit := minf(physical.x / float(reference.x), physical.y / float(reference.y))
	var size := physical / maxf(fit, 0.01)
	var safe := DisplayServer.get_display_safe_area() if _mobile else Rect2i()
	var left_handed := _result.preferences.left_handed
	var key := "%s %s %s %s" % [size, physical, safe, left_handed]
	if key == _last_display:
		return
	if not _last_display.is_empty() and is_instance_valid(_touch):
		_touch.clear_touches()
	_last_display = key
	var scale := size / physical if physical.x > 0 and physical.y > 0 else Vector2.ONE
	var start := Vector2.ZERO
	var end := size
	if safe.has_area() and safe.size.x >= physical.x * 0.60 and safe.size.y >= physical.y * 0.60:
		start = (Vector2(safe.position) * scale).clamp(Vector2.ZERO, size)
		end = (Vector2(safe.end) * scale).clamp(Vector2.ZERO, size)
	var margin := Vector2(36.0, 27.0)
	start += margin
	end -= margin
	$Camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	$Camera.fov = 40.0 if portrait else 45.0
	$Camera.v_offset = -0.65 if portrait else 0.0
	_objective_width = minf(670.0 if portrait else 585.0, end.x - start.x - (136.0 if portrait else 320.0))
	_objectives.position = start
	_fit_objectives()
	if left_handed:
		_place(_pause, Vector2(start.x, start.y), Vector2(116, 110))
		_place(_career_button, Vector2(start.x + 132, start.y), Vector2(146, 110))
		_place(_limits, Vector2(start.x, start.y + 120), Vector2(313, 120))
	else:
		_place(_pause, Vector2(end.x - 116, start.y), Vector2(116, 110))
		_place(_career_button, Vector2(end.x - 278, start.y), Vector2(146, 110))
		_place(_limits, Vector2(end.x - 313, start.y + 120), Vector2(313, 120))
	# The limits plate grows with its line count, so the charge button hangs
	# off the plate's real bottom edge instead of a fixed offset.
	_tnt_button.size = Vector2(220, 96)
	_anchor_tnt_button()
	var coach_width := minf(920.0, end.x - start.x - (0.0 if portrait else 500.0))
	_coach.text = "Swipe on the left to swing  ·  Drag the right to orbit  ·  Pinch to zoom" if left_handed \
		else "Swipe on the right to swing  ·  Drag the left to orbit  ·  Pinch to zoom"
	if _mouse_play:
		_coach.text = "Drag up on the left to swing   ·   Drag the right to orbit" if left_handed else "Drag up on the right to swing   ·   Drag the left to orbit"
	if crane.dozer:
		_coach.text = "Joystick to drive and steer  ·  Rail to lift blade  ·  Drag to orbit"
	_place(_coach, Vector2((start.x + end.x - coach_width) * 0.5, end.y - (324.0 if portrait else 115.0)),
		Vector2(coach_width, 0))
	var board_width := minf(1600.0, end.x - start.x)
	if _board.is_briefing():
		_place(_board, Vector2.ZERO, size)
		_board.layout_briefing(Rect2(start, end - start), portrait)
	else:
		var board_size := Vector2(board_width, end.y - start.y - 24)
		_place(_board, Vector2((start.x + end.x - board_width) * 0.5, start.y + 12), board_size)
		_board.layout_catalog(board_size)
	_place(_banner, Vector2((start.x + end.x - 670.0) * 0.5, start.y + (270.0 if portrait else 10.0)),
		Vector2(640.0, 112.0))
	_diagnostics.position = start + Vector2(0, 170)
	var pause_width := minf(590.0, end.x - start.x)
	_place(_pause_sheet, Vector2(start.x if left_handed else end.x - pause_width, start.y + 120), Vector2(pause_width, 0))
	_result.layout(Rect2(start, end - start), portrait)
	if is_instance_valid(_touch):
		_touch.layout(Rect2(start, end - start), left_handed)
		_trace_gesture("layout", {"safe": str(safe), "viewport": str(size)})


func _place(control: Control, point: Vector2, dimensions: Vector2) -> void:
	control.position = point
	control.size = dimensions


## Keep the charge button just under the limits plate. The plate grows with
## its line count (a timed job adds a clock line), so a fixed offset can
## overlap it.
func _anchor_tnt_button() -> void:
	if not is_instance_valid(_tnt_button) or not is_instance_valid(_limits):
		return
	if not _tnt_button.visible:
		return
	var left_handed := _result.preferences.left_handed
	var plate := _limits.get_global_rect()
	var x := plate.position.x if left_handed else plate.end.x - _tnt_button.size.x
	_tnt_button.position = Vector2(x, plate.end.y + 10.0)


func _fit_objectives() -> void:
	_objectives.size = Vector2(_objective_width, 0)


func _swipe_swing(strength: float, sideways: float) -> void:
	if crane.arm and crane.arm.busy():
		return
	crane.swipe_swing(strength, sideways)
	_play_gesture(lerpf(0.88, 1.23, strength))
	_trace_gesture("swing", {"power": strength, "direction": sideways, "travel": str(crane.travel_offset()), "height": crane.hoist_fraction()})


func _swipe_height(amount: float) -> void:
	crane.swipe_height(amount)


func _swipe_drive(offset: Vector2) -> void:
	crane.touch_drive = offset
	if offset.is_zero_approx():
		_trace_gesture("drive stop", {"travel": str(crane.travel_offset())})


func _play_gesture(pitch: float) -> void:
	_gesture_voice.pitch_scale = pitch
	_gesture_voice.play()


func _reset_camera(point: Vector2) -> void:
	if _attempt.state != ContractAttempt.State.ACTIVE or _attempt.paused:
		return
	var camera := $Camera as Camera3D
	var origin := camera.project_ray_origin(point)
	var target := origin + camera.project_ray_normal(point) * 55.0
	var ray := PhysicsRayQueryParameters3D.create(origin, target, Graybox.TARGET | Graybox.TOOL | Graybox.DEBRIS)
	if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		_camera_gestures.reset()
		_trace_gesture("reset")


func _trace_gesture(kind: String, extra: Dictionary = {}) -> void:
	if OS.is_debug_build():
		var record := {"kind": kind, "yaw": _camera_gestures.yaw, "tilt": _camera_gestures.tilt,
			"zoom": _camera_gestures.zoom, "swings": _attempt.swings, "detached": wall.detached_count}
		record.merge(extra)
		print("LANDSCAPE_GESTURE ", JSON.stringify(record))


func _start_metrics(_point: Vector3, _intensity: float, direct: bool) -> void:
	if direct:
		_metrics.start(_result.preferences.low)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_site") and not event.is_echo():
		_restart()


func _restart() -> void:
	if not _can_leave():
		return
	_save_gesture_settings()
	_restart_pending = true
	_attempt.state = ContractAttempt.State.EXITING
	get_tree().paused = false
	get_tree().reload_current_scene()


func _next_site() -> void:
	if ContractSave.sandbox:
		return
	if _can_leave():
		_open_board()
		_board.show_briefing(Catalog.next(site))


func _open_site(index: int) -> void:
	if not _can_leave() and not (brief_on_open and _attempt.state == ContractAttempt.State.READY):
		return
	_save_gesture_settings()
	_restart_pending = true
	_attempt.state = ContractAttempt.State.EXITING
	get_tree().paused = false
	get_tree().change_scene_to_file(Catalog.SPECS[index].scene_path)


func _can_leave() -> bool:
	return not _restart_pending and (_attempt.state == ContractAttempt.State.ACTIVE
		or (_attempt.state == ContractAttempt.State.RESULTS and _result_saved))


func _open_board() -> void:
	if not _can_leave():
		return
	_board_was_paused = get_tree().paused
	_result.silence()
	_result.hide()
	_banner.hide()
	_backdrop.show()
	_board.show_career(_career)
	_career_button.hide()
	_set_paused(true)


func _close_board() -> void:
	if _board.is_briefing():
		_board.display_contracts()
		return
	if exit_to_menu:
		get_tree().paused = false
		_restart_pending = true
		get_tree().change_scene_to_file(MENU)
		return
	if brief_on_open and _attempt.state == ContractAttempt.State.READY:
		_board.show_home(site)
		return
	_board.hide()
	_backdrop.hide()
	if _attempt.state == ContractAttempt.State.RESULTS:
		_result.show()
		_career_button.show()
	else:
		_set_paused(_board_was_paused)


func _score_feedback(id: StringName, direct: bool) -> void:
	if direct:
		var now := Time.get_ticks_msec()
		_combo = _combo + 1 if now - _latest_hit <= 2200 else 1
		_best_combo = maxi(_best_combo, _combo)
		_latest_hit = now
		if _combo in [3, 5, 8, 12, 17, 25]:
			_banner.announce("COMBO ×%d" % _combo, "Consecutive direct strikes  ·  +%d coins" % ContractRules.combo_bonus(_combo), 3)
		elif _attempt.swings != _perfect_swing and (ContractRules.precise(site, wall.direct_hits) \
				or (site == 1 and id in [&"LeftSupport", &"RightSupport"])):
			_perfect_swing = _attempt.swings
			_banner.announce("PERFECT HIT!", "Critical support struck", 1)
		if wall.last_intensity / 12.0 >= 0.85 and wall.peak_cascade < 4 and now - _massive_at >= 3000:
			_massive_at = now
			_banner.announce("MASSIVE IMPACT!", "Full-force strike", 2)
	if wall.peak_cascade >= 4 and _chain_tier < 1:
		_chain_tier = 1
		var chain_node := wall.get_node(NodePath(id)) as Node3D
		if chain_node:
			_effects.rumble(chain_node.global_position, 0.6)
		_banner.announce("CHAIN REACTION!", "Connected sections giving way", 4)
	if wall.peak_cascade >= 10 and _chain_tier < 2:
		_chain_tier = 2
		var released := wall.get_node(NodePath(id)) as Node3D
		var surface := &"stone"
		if released and released.get("surface") != null:
			surface = StringName(released.get("surface"))
		_effects.major_collapse(released.global_position, surface)
		_flash_impact(1.0)
		_banner.announce("MAJOR COLLAPSE!", "Ten connected sections released", 5)


func _flash_impact(strength: float) -> void:
	if _result.preferences.reduced:
		return
	if not is_instance_valid(_flash):
		return
	_flash.show()
	var alpha := clampf(0.35 * strength, 0.12, 0.55)
	_flash.modulate = Color(1, 0.92, 0.55, alpha)
	var t := create_tween()
	t.tween_property(_flash, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_callback(_flash.hide)


func _input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.physical_keycode == KEY_F8 and event.pressed and not event.echo:
		_diagnostics.visible = not _diagnostics.visible
	if is_instance_valid(_pause) and event.is_action_pressed("ui_cancel") and not event.is_echo():
		if _board.visible:
			_close_board()
		else:
			_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if not is_instance_valid(_result):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_result.silence()
		_banner.hide()
		if _board.visible:
			_board_was_paused = true
		_set_paused(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _board.visible:
			_close_board()
		else:
			_set_paused(not get_tree().paused)


func _set_paused(value: bool) -> void:
	if _attempt.state != ContractAttempt.State.ACTIVE and _attempt.state != ContractAttempt.State.RESOLVING:
		return
	if value:
		_metrics.discard()
		_clear_controls()
	else:
		_save_gesture_settings()
	_attempt.paused = value
	get_tree().paused = value
	_pause.text = "Resume" if value else "Pause"
	var can_abandon := value and _attempt.state == ContractAttempt.State.ACTIVE
	_pause.visible = not _board.visible
	_career_button.visible = value and not _board.visible
	_limits.visible = not value and not _board.visible
	# The charge button belongs to the live HUD: it must not sit under the
	# pause sheet or the result panel.
	_tnt_button.visible = not value and not _board.visible and _tnt_left > 0
	if value and is_instance_valid(_tnt):
		_tnt.aim_at(null)
	if value:
		_fade_coach()
	can_abandon = can_abandon and not _board.visible
	_pause_scrim.visible = can_abandon
	_pause_sheet.visible = can_abandon
	_reset.visible = can_abandon
	_next.visible = can_abandon and not ContractSave.sandbox
	_end.visible = can_abandon
	_pause_notice.visible = can_abandon
	_pause_notice.text = "Free play — nothing is saved." if ContractSave.sandbox else "Leaving ends this attempt."
	if is_instance_valid(_settings):
		_settings.visible = can_abandon
	if is_instance_valid(_pause_shake):
		_pause_shake.set_pressed_no_signal(_result.preferences.camera_shake)
		_pause_shake.visible = can_abandon
		_pause_reduced.set_pressed_no_signal(_result.preferences.reduced)
		_pause_reduced.visible = can_abandon
		var active := not value and _attempt.state == ContractAttempt.State.ACTIVE
		_touch.visible = active
		_touch.set_process_input(active)


func _save_gesture_settings() -> void:
	if is_instance_valid(_settings) and _settings.visible:
		_settings.save()


func _clear_controls() -> void:
	if _effects:
		_effects.clear_motion()
	for action: StringName in [&"swing", &"slew_left", &"slew_right", &"raise_ball", &"lower_ball",
			&"drive_left", &"drive_right", &"drive_forward", &"drive_back"]:
		Input.action_release(action)
	crane.clear_input()
	if is_instance_valid(_touch):
		_touch.clear_touches()


func _begin_attempt() -> void:
	var started := false
	if ContractSave.sandbox:
		started = _career.open() and _attempt.start(1, site)
	else:
		started = _career.open() and _attempt.start(_career.begin(Catalog.SPECS[site].id), site)
	_update_wallet()
	_update_readout(wall.detached_count)
	_set_controls_visible(started)
	crane.set_physics_process(started)
	get_tree().paused = not started
	if not started:
		_result.present("Career unavailable", _career.error, "Retry save")
		return
	_effects.engine_start(crane.global_position)
	var xp := int(_career.career().xp)
	var spec := Catalog.SPECS[site]
	if spec.collection_bay.has_area() and not ContractSave.sandbox and xp >= CareerProgress.DOZER_XP and _result.preferences.bulldozer:
		wall.collecting = true
		crane.equip_bulldozer(deg_to_rad(spec.dozer_heading_degrees))
		_camera_offset = Vector3(4.1, 9.2, 8.1)
		_camera_gestures.place($Camera, _camera_focus, _camera_offset, 0.0)
		if _scenery:
			_scenery.position.z -= 1.9
		crane.dozer.pressure.connect(wall.push_barrier)
		crane.dozer.protected_contact.connect(func() -> void: wall.protected_damage = true)
		crane.dozer.scrape.connect(_effects.scrape)
		Graybox.mark_bay($Site, spec.collection_bay)
		if is_instance_valid(_touch):
			_touch.bulldozer = true
		_last_display = ""
		_layout_hud()
		_update_readout(0)
	elif spec.allows_excavator and not ContractSave.sandbox and xp >= CareerProgress.EXCAVATOR_XP and _result.preferences.excavator:
		crane.equip_excavator()
		_update_readout(wall.detached_count)
	crane.hoist_rate = 1.65 if xp >= CareerProgress.HOIST_XP and _result.preferences.precision_hoist else 1.2
	if _result.preferences.tuned:
		if crane.arm:
			crane.arm.return_rate = Shop.rate("return", _career.tier("return"))
		elif crane.dozer:
			crane.dozer.lift_rate = Shop.rate("lift", _career.tier("lift"))
		else:
			crane.hoist_rate *= Shop.rate("winch", _career.tier("winch"))
	if spec.time_limit > 0 and _result.preferences.overtime and _career.tier("overtime") > 0:
		_attempt.extra_seconds = Shop.ITEMS.overtime.step
		_update_readout(wall.detached_count)
	if xp >= CareerProgress.HAZARD_XP and _result.preferences.hazard:
		Materials.hazard(crane)
	elif _result.preferences.coastal and _career.tier("coast") > 0:
		Materials.coastal(crane)
	elif xp >= CareerProgress.PAINT_XP and _result.preferences.foundry_gold:
		crane.apply_foundry_finish()
	_result.hide()
	_result_scrim.hide()
	if ContractSave.sandbox:
		_reset.text = "Reset site"
		_end.text = "Exit free play"
	if ((_mobile or _mouse_play) and (wall.collecting or _career.best(spec.id) == 0)
			and not ContractSave.sandbox):
		_coach.modulate.a = 1.0
		_coach.show()
		if spec.id == "first_swing" and is_instance_valid(_touch) and not wall.collecting:
			_touch.guide(true, _result.preferences.reduced)
		create_tween().tween_callback(_fade_coach).set_delay(11.0)


func _fade_coach() -> void:
	if is_instance_valid(_touch):
		_touch.guide(false)
	if not _coach.visible or (_coach_motion and _coach_motion.is_running()):
		return
	if _result.preferences.reduced:
		_coach.hide()
		return
	_coach_motion = create_tween()
	_coach_motion.tween_property(_coach, "modulate:a", 0.0, 0.35)
	_coach_motion.tween_callback(_coach.hide)


func _update_wallet() -> void:
	_wallet.text = "%d coins · Best %d/3 stars" % [_career.coins(), _career.best(Catalog.SPECS[site].id)]
	if not _career.notice.is_empty():
		_wallet.text += "\n" + _career.notice


func _set_controls_visible(value: bool) -> void:
	_pause.visible = value
	_career_button.hide()
	_objectives.visible = value
	_limits.visible = value
	_tnt_button.visible = value and _tnt_left > 0
	if not value:
		_pause_scrim.hide()
		_pause_sheet.hide()
	if is_instance_valid(_touch):
		_touch.visible = value
		_touch.set_process_input(value)
		if not value:
			_settings.hide()


func _end_attempt() -> void:
	if ContractSave.sandbox:
		_exit_sandbox()
		return
	if _attempt.abort():
		_show_result()


func _exit_sandbox() -> void:
	_effects.engine_shutdown(crane.global_position)
	ContractSave.sandbox = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU)


func _show_result() -> void:
	if ContractSave.sandbox:
		return
	_effects.engine_shutdown(crane.global_position)
	if OS.is_debug_build():
		_metrics.finish(Catalog.SPECS[site].title.to_upper(), wall)
	_clear_controls()
	crane.set_physics_process(false)
	_set_controls_visible(false)
	_reset.hide()
	_next.hide()
	_end.hide()
	_pause_notice.hide()
	_coach.hide()
	get_tree().paused = true
	_result_scrim.show()
	_update_readout(wall.detached_count)

	var previous_rank := CareerProgress.rank(int(_career.career().xp))
	var payment := _career.settle(_attempt.id, Catalog.SPECS[site].id, _attempt.stars,
		{"progress": _attempt.progress, "swings": _attempt.swings, "cascade": wall.peak_cascade,
		"elapsed": _attempt.elapsed, "combo": _best_combo,
		"clean": not wall.protected_damage and not _restricted_breach and not wall.salvage_damaged,
		"precise": ContractRules.precise(site, wall.direct_hits)})
	var status := int(payment.status)
	if status == ContractSave.Status.STALE:
		_result_saved = true
		_career_button.show()
		_attempt.outcome = ContractAttempt.Outcome.UNSETTLED
		_update_wallet()
		_result.present("Attempt unavailable", "This attempt has closed. Your saved balance is shown above.",
			"Retry", "Next contract")
		return
	_result_saved = status == ContractSave.Status.APPLIED or status == ContractSave.Status.DUPLICATE
	if not _result_saved:
		var reason := _career.error if not _career.error.is_empty() else "The attempt receipt no longer matches."
		_result.present("Reward not saved", reason, "Retry save")
		return
	_career_button.show()
	_update_wallet()
	var receipt: Dictionary = payment.receipt
	if _attempt.outcome == ContractAttempt.Outcome.CLEARED:
		_result.set_award(_attempt.stars, int(receipt.earned), int(receipt.get("xp", 0)))
		var spec := Catalog.SPECS[site]
		var details := "%s  ·  %d%% demolished  ·  %s" % [spec.title, _attempt.progress, _swing_count(_attempt.swings)]
		if wall.collecting:
			details = "%s  ·  %d pieces parked  ·  %s" % [spec.title, wall.collected, _swing_count(_attempt.swings)]
		if Catalog.next(site) == Catalog.ORDER[0]:
			details = "Campaign complete  ·  " + details
		elif wall.detached_weight == wall.total_weight and wall.peak_cascade >= 10:
			details = "TOTAL COLLAPSE · " + details
		elif _attempt.precision and not wall.protected_damage:
			details = "CLEAN DEMOLITION · " + details
		if int(receipt.get("daily_bonus", 0)) > 0:
			details += "  ·  +%d Today's Job" % int(receipt.daily_bonus)
		if int(receipt.get("combo_bonus", 0)) > 0:
			details += "  ·  +%d Combo x%d" % [int(receipt.combo_bonus), _best_combo]
		var objectives: Array[String] = [Shop.objective(spec.primary, spec.time_limit, _attempt.extra_seconds), spec.efficiency, spec.mastery_label]
		var rows: Array[String] = spec.dozer_objectives() if wall.collecting else objectives
		rows.append("Full clear · clean · inside par" if spec.mark_percent >= 100
			else "%d%% · clean · inside par" % spec.mark_percent)
		_result.set_evaluation(rows,
			[true, _attempt.efficiency_met, _attempt.precision, bool(receipt.get("mark", false))],
			bool(receipt.improved), wall.collecting)
		if status == ContractSave.Status.APPLIED:
			_unannounced = receipt.duplicate()
			var new_rank := CareerProgress.rank(int(_career.career().xp))
			if new_rank != previous_rank:
				_unannounced["rank"] = new_rank
		_result.present("Contract complete", details,
			"Next contract" if Catalog.next(site) != 0 else "First contract", "Replay", true)
		_bonus_attempt = int(receipt.attempt)
		if not ContractSave.guest and _career.can_offer(_bonus_attempt):
			_ads.preload_offer("result")
		if not _result.preferences.reduced and not _showcase:
			var from := $Camera.position as Vector3
			var focus := _camera_focus
			_showcase = create_tween().set_parallel(true)
			_showcase.tween_method(func(part: float) -> void:
				$Camera.position = focus + (from - focus).rotated(Vector3.UP, 0.18 * part) * lerpf(1.0, 0.91, part)
				$Camera.look_at(focus), 0.0, 1.0, 0.78).set_trans(Tween.TRANS_SINE)
			_result_scrim.modulate.a = 0.0
			_showcase.tween_property(_result_scrim, "modulate:a", 1.0, 0.55)
	else:
		var outcome := "Collapse incomplete"
		if _attempt.outcome == ContractAttempt.Outcome.ABORTED:
			outcome = "Attempt ended"
		elif _attempt.outcome == ContractAttempt.Outcome.LIMIT:
			outcome = "Contract limit reached"
		elif _attempt.outcome == ContractAttempt.Outcome.SALVAGE_DAMAGED:
			outcome = "Salvage damaged"
		elif _attempt.outcome == ContractAttempt.Outcome.LOST_DEBRIS:
			outcome = "Debris left the site"
		_result.present(outcome, "%d%% demolished · 0 coins" % _attempt.progress, "Retry", "Next contract")


func _announce_unlocks() -> void:
	var receipt := _unannounced
	_unannounced = {}
	var medals: Array = receipt.get("medals", [])
	var gear: Array = receipt.get("equipment", [])
	var rank: String = receipt.get("rank", "")
	if not medals.is_empty():
		for medal: Dictionary in CareerProgress.MEDALS:
			if medal.id == medals.back():
				var detail: String = "%s · %s" % [medal.tier, medal.name]
				if medals.size() > 1:
					detail += "  +%d in Trophy Room" % (medals.size() - 1)
				_banner.announce("Achievement unlocked", detail, 10, CareerBoard.ART[medal.tier])
				break
	if rank.is_empty() and gear.is_empty():
		return
	var title := "Rank promoted" if not rank.is_empty() else "Equipment unlocked"
	var details := PackedStringArray()
	if not rank.is_empty():
		details.append(rank)
	for item: String in gear:
		details.append(item)
	var announce := func() -> void:
		if _result.visible:
			_banner.announce(title, " · ".join(details), 11)
	if medals.is_empty():
		announce.call()
	else:
		create_tween().tween_callback(announce).set_delay(3.5)


func _result_primary() -> void:
	if _attempt.state == ContractAttempt.State.READY:
		_begin_attempt()
	elif not _result_saved:
		_show_result()
	elif _attempt.outcome == ContractAttempt.Outcome.CLEARED:
		_next_site()
	else:
		_restart()


func _result_secondary() -> void:
	if _attempt.outcome == ContractAttempt.Outcome.CLEARED:
		_restart()
	else:
		_next_site()


func _on_brace_blocked(id: StringName) -> void:
	if _brace_shown.has(id):
		return
	_brace_shown[id] = true
	_banner.announce("SUPPORT BRACED", "Release its pin before this section can fall", 1)


func _update_readout(_detached: int) -> void:
	_readout.text = Catalog.SPECS[site].title
	if ContractSave.sandbox:
		var sandbox_percent := ContractRules.percent(wall.detached_weight, wall.total_weight)
		if _progress_motion:
			_progress_motion.kill()
		if _result.preferences.reduced:
			_progress_bar.value = sandbox_percent
		else:
			_progress_motion = create_tween()
			_progress_motion.tween_property(_progress_bar, "value", float(sandbox_percent), 0.24).set_trans(Tween.TRANS_CUBIC)
		_limits.text = "FREE PLAY\nSwings %d" % _attempt.swings
		_hint.text = "%d%% demolished\nFree play — no clock, no limits, nothing saved. Reset from Pause." % sandbox_percent
		return
	if _attempt.update_progress(wall.detached_weight, wall.total_weight, wall.recovered, wall.clearance_ready):
		_clear_controls()
		crane.set_physics_process(false)
		if is_instance_valid(_touch):
			_touch.hide()
			_touch.set_process_input(false)
	var spec := Catalog.SPECS[site]
	var percent := ContractRules.percent(wall.detached_weight, wall.total_weight)
	if wall.collecting:
		percent = ContractRules.percent(wall.collected, wall.piece_count())
	if _progress_motion:
		_progress_motion.kill()
	if _result.preferences.reduced:
		_progress_bar.value = percent
	else:
		_progress_motion = create_tween()
		_progress_motion.tween_property(_progress_bar, "value", float(percent), 0.24).set_trans(Tween.TRANS_CUBIC)
	var objective := "Waiting for debris to settle…" if _attempt.state == ContractAttempt.State.RESOLVING \
		else "%d%% / %d%% required" % [percent, Catalog.SPECS[site].target_percent]
	var counters := PackedStringArray()
	if spec.swing_limit > 0:
		counters.append("%s left" % _swing_count(maxi(0, spec.swing_limit - _attempt.swings)))
	if spec.time_limit > 0.0:
		counters.append(("%ds left  ·  +5s" if _attempt.extra_seconds else "%ds left") % ceili(maxf(0.0, spec.time_limit + _attempt.extra_seconds - _attempt.elapsed)))
	counters.append("%s %d   /   Par %d" % ["Passes" if wall.collecting else "Swings", _attempt.swings, spec.par])
	# Protection status on one compact line: the HUD limits block has a
	# fixed footprint, so extra facts share a row instead of stacking.
	var safety := PackedStringArray()
	if not spec.protected_objects.is_empty():
		safety.append("â—†%d %s" % [spec.protected_objects.size(),
			"BROKEN" if wall.protected_damage else "safe"])
	if not spec.salvage_piece.is_empty():
		safety.append("Crate %s" % ("recovered" if wall.recovered else ("DAMAGED" if wall.salvage_damaged else "waiting")))
	if spec.clearance_zone.has_area():
		safety.append("Approach %s" % ("clear" if wall.clearance_ready else "blocked"))
	if not safety.is_empty():
		counters.append("   ·   ".join(safety))
	if spec.mastery == Spec.Mastery.CHAIN:
		counters.append("Best chain %d / %d" % [wall.peak_cascade, spec.chain_goal])
	elif spec.mastery == Spec.Mastery.TIME:
		var remaining := ceili(maxf(0.0, spec.mastery_seconds - _attempt.elapsed))
		counters.append("Mastery %ds" % remaining if remaining > 0 else "Mastery expired")
	_limits.text = "\n".join(counters)
	_anchor_tnt_button()
	if spec.clearance_zone.has_area() and wall.detached_weight == wall.total_weight and not wall.clearance_ready:
		objective = "Keep the marked approach clear of rubble"
	if not spec.salvage_piece.is_empty() and not wall.recovered:
		objective += " · Waiting for crate recovery"
	if wall.collecting:
		objective = "Parked %d / %d  ·  Clear the lane" % [wall.collected, wall.piece_count()]
	if wall.protected_damage or _restricted_breach:
		objective += " · Site protection breached"
	var hint := spec.hud_hint if not spec.hud_hint.is_empty() else spec.tutorial
	if wall.collecting:
		hint = "Push low into the green bay, then let the pieces settle." if wall.detached_count else spec.dozer_hint
	if crane.arm and site == 0:
		hint = "Swipe to extend the bucket. Use the height rail to aim low."
	if not wall.braced_until.is_empty():
		hint = "A braced support is locked. Release its pin before it can be knocked out."
	if _mouse_play:
		hint = hint.replace("Swipe", "Drag")
	elif not _mobile and spec.id == "first_swing":
		hint = "Space to extend the bucket. Q/E adjust height." if crane.arm else "Hold and release Space to swing. A/D aim. Q/E adjust height."
	_hint.text = "%s\n%s" % [objective, hint]


func _swing_count(count: int) -> String:
	if wall.collecting:
		return "%d %s" % [count, "pass" if count == 1 else "passes"]
	return "%d %s" % [count, "swing" if count == 1 else "swings"]


func _site_box(at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = Graybox.SITE
	body.collision_mask = 0
	Graybox.collider(body, dimensions)
	var visual: MeshInstance3D = null
	if color.a > 0.0:
		visual = Graybox.box(body, Vector3.ZERO, dimensions, color)
	$Site.add_child(body)
	return visual


func _label(parent: Control, content: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#182129"))
	parent.add_child(label)
	return label


