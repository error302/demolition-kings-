extends PanelContainer

const CLEAR_CUE := preload("res://assets/audio/contract_clear.wav")
const STAR_ON := preload("res://assets/awards/star-earned.png")
const STAR_OFF := preload("res://assets/awards/star-locked.png")
const NOTES := [preload("res://assets/awards/chime-1.wav"), preload("res://assets/awards/chime-2.wav"),
	preload("res://assets/awards/chime-3.wav"), preload("res://assets/awards/chime-4.wav")]
const Preferences := preload("res://scripts/ui/reward_preferences.gd")

signal primary_pressed
signal secondary_pressed
signal celebration_finished

var _title: Label
var _details: Label
var _primary: Button
var _secondary: Button
var _cue: AudioStreamPlayer
var _played_cue := false
var preferences := Preferences.new()
var _star_row: HBoxContainer
var _stars: Array[TextureRect] = []
var _rewards: Label
var _particles: CPUParticles2D
var _sequence: Tween
var _pop: Tween
var _earned_stars := 0
var _coins := 0
var _xp := 0


func _ready() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#182228")
	panel.border_width_left = 1
	panel.border_width_right = 1
	panel.border_color = Color("#eabe60")
	panel.border_width_top = 5
	panel.border_width_bottom = 2
	panel.set_corner_radius_all(7)
	panel.content_margin_left = 34
	panel.content_margin_right = 34
	panel.content_margin_top = 20
	panel.content_margin_bottom = 20
	panel.shadow_color = Color(0, 0, 0, 0.43)
	panel.shadow_size = 15
	add_theme_stylebox_override("panel", panel)
	grow_vertical = Control.GROW_DIRECTION_BEGIN

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 49)
	_title.add_theme_color_override("font_color", Color("#ffce58"))
	column.add_child(_title)
	_star_row = HBoxContainer.new()
	_star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_star_row.add_theme_constant_override("separation", 20)
	column.add_child(_star_row)
	for index in range(3):
		var icon := TextureRect.new()
		icon.texture = STAR_OFF
		icon.custom_minimum_size = Vector2(100, 100)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_star_row.add_child(icon)
		_stars.append(icon)
	_rewards = Label.new()
	_rewards.add_theme_font_size_override("font_size", 34)
	_rewards.add_theme_color_override("font_color", Color("#ffd479"))
	_rewards.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_rewards)
	_details = Label.new()
	_details.add_theme_font_size_override("font_size", 27)
	_details.add_theme_color_override("font_color", Color("#ebf1f4"))
	_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_details)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 16)
	column.add_child(actions)
	_primary = _button(actions, true)
	_secondary = _button(actions, false)
	_primary.pressed.connect(func() -> void: primary_pressed.emit())
	_secondary.pressed.connect(func() -> void: secondary_pressed.emit())
	_cue = AudioStreamPlayer.new()
	_cue.stream = CLEAR_CUE
	_cue.bus = &"Achievement"
	add_child(_cue)
	_particles = CPUParticles2D.new()
	_particles.emitting = false
	_particles.one_shot = true
	_particles.amount = 18
	_particles.lifetime = 0.52
	_particles.explosiveness = 0.94
	_particles.texture = STAR_ON
	_particles.direction = Vector2.UP
	_particles.spread = 75.0
	_particles.initial_velocity_min = 45
	_particles.initial_velocity_max = 130
	_particles.gravity = Vector2(0, 210)
	_particles.scale_amount_min = 0.012
	_particles.scale_amount_max = 0.027
	add_child(_particles)
	hide()


func present(title: String, details: String, primary: String, secondary := "", celebrate := false) -> void:
	_title.text = title
	_details.text = details
	_primary.text = primary
	_secondary.text = secondary
	_secondary.visible = not secondary.is_empty()
	_star_row.visible = celebrate
	_rewards.visible = celebrate
	show()
	if celebrate and not _played_cue:
		_played_cue = true
		_celebrate.call_deferred()


func set_award(stars: int, coins: int, xp: int) -> void:
	_earned_stars = stars
	_coins = coins
	_xp = xp


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _sequence and _sequence.is_running():
			silence()
			celebration_finished.emit()


func _draw() -> void:
	var rim := Color("#9c753899")
	for index in range(3):
		var shift := float(index) * 9.0
		draw_line(Vector2(22 + shift, 28), Vector2(32 + shift, 18), rim, 3.0, true)
		draw_line(Vector2(size.x - 32 - shift, 28), Vector2(size.x - 22 - shift, 18), rim, 3.0, true)


func _celebrate() -> void:
	for icon in _stars:
		icon.texture = STAR_OFF
	_rewards.text = "+0 coins   /   +0 XP"
	if preferences.reduced:
		for index in range(_earned_stars):
			_stars[index].texture = STAR_ON
		_counter(1.0)
		_cue.stream = CLEAR_CUE
		_cue.play()
		preferences.pulse(38)
		celebration_finished.emit()
		return
	_sequence = create_tween()
	_sequence.tween_interval(0.22)
	for index in range(_earned_stars):
		_sequence.tween_callback(_reveal.bind(index))
		_sequence.tween_interval(0.26)
	_sequence.tween_method(_counter, 0.0, 1.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sequence.tween_callback(func() -> void:
		_cue.stream = NOTES[3]
		_cue.play()
		preferences.pulse(48))
	_sequence.tween_interval(0.32)
	_sequence.finished.connect(func() -> void: celebration_finished.emit())


func _reveal(index: int) -> void:
	var icon := _stars[index]
	icon.texture = STAR_ON
	icon.pivot_offset = icon.size * 0.5
	icon.scale = Vector2.ONE * 0.68
	_pop = create_tween()
	_pop.tween_property(icon, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_particles.position = icon.get_global_rect().get_center() - global_position
	_particles.restart()
	_particles.emitting = true
	_cue.stream = NOTES[index]
	_cue.play()


func _counter(part: float) -> void:
	_rewards.text = "+%d coins   /   +%d XP" % [roundi(_coins * part), roundi(_xp * part)]


func silence() -> void:
	_cue.stop()
	if _sequence and _sequence.is_running():
		_sequence.kill()
		for index in range(_earned_stars):
			_stars[index].texture = STAR_ON
		_counter(1.0)
	if _pop and _pop.is_running():
		_pop.kill()
	for icon in _stars:
		icon.scale = Vector2.ONE
	_particles.emitting = false


func _button(container: HBoxContainer, primary: bool) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 88
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 30)
	for state: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#efbe5e") if primary else Color("#253641")
		if state == "hover":
			style.bg_color = style.bg_color.lightened(0.12)
		elif state == "pressed":
			style.bg_color = style.bg_color.darkened(0.12)
		style.border_width_bottom = 3
		style.border_color = Color("#8e632a") if primary else Color("#405866")
		style.set_corner_radius_all(5)
		button.add_theme_stylebox_override(state, style)
	if primary:
		for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(color, Color("#242015"))
	container.add_child(button)
	return button
