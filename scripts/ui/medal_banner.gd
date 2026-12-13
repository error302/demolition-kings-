extends PanelContainer

const MEDAL_CUE := preload("res://assets/audio/contract_clear.wav")
const STING_PERFECT := preload("res://assets/audio/lib_achievement_perfect.wav")
const STING_CHAIN := preload("res://assets/audio/lib_achievement_chain.wav")
const STING_MAJOR := preload("res://assets/audio/lib_achievement_major.wav")

var preferences: RefCounted
var _player := AnimationPlayer.new()
var _sweep := ColorRect.new()
var _title := Label.new()
var _copy := Label.new()
var _icon := TextureRect.new()
var _voice := AudioStreamPlayer.new()
var _sting := AudioStreamPlayer.new()
var _until := 0
var _priority := 0
var _punch: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color("#10181f00"), Color("#172630ed"),
		Color("#172630e5"), Color("#10181f00")])
	var ink := GradientTexture2D.new()
	ink.gradient = ramp
	ink.width = 256
	ink.height = 8
	ink.fill_to = Vector2(1, 0)
	var style := StyleBoxTexture.new()
	style.texture = ink
	style.content_margin_left = 66
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.content_margin_right = 20
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 13)
	add_child(row)
	_icon.custom_minimum_size = Vector2(58, 58)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	for label in [_title, _copy]:
		label.add_theme_color_override("font_shadow_color", Color("#13191d"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 2)
	_title.add_theme_font_size_override("font_size", 31)
	_title.add_theme_color_override("font_color", Color("#ffd17c"))
	_copy.add_theme_font_size_override("font_size", 22)
	words.add_child(_title)
	words.add_child(_copy)
	_sweep.name = "Sweep"
	_sweep.z_index = 1
	_sweep.color = Color(1, 0.84, 0.49, 0.08)
	_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sweep)
	_sweep.size = Vector2(46, 120)
	_sweep.rotation = 0.27
	add_child(_player)
	_player.root_node = NodePath("..")
	var sweep := Animation.new()
	sweep.length = 0.64
	var track := sweep.add_track(Animation.TYPE_VALUE)
	sweep.track_set_path(track, NodePath("Sweep:position"))
	sweep.track_insert_key(track, 0.0, Vector2(-55, -10))
	sweep.track_insert_key(track, 0.64, Vector2(690, -10))
	var library := AnimationLibrary.new()
	library.add_animation(&"sweep", sweep)
	_player.add_animation_library(&"", library)
	_voice.stream = MEDAL_CUE
	_voice.bus = &"Achievement"
	add_child(_voice)
	_sting.bus = &"Achievement"
	add_child(_sting)
	hide()


func announce(title: String, details: String, priority: int, emblem: Texture2D = null) -> void:
	if visible and priority <= _priority:
		return
	_priority = priority
	_until = Time.get_ticks_msec() + (3300 if emblem else 1350)
	_title.text = title
	_copy.text = details
	_icon.texture = emblem
	_icon.visible = emblem != null
	_sweep.visible = not preferences.reduced
	if _sweep.visible:
		_player.stop()
		_player.play(&"sweep")
	if emblem:
		_voice.play()
		preferences.pulse(36)
	elif priority >= 1:
		_sting.stream = STING_MAJOR if priority >= 5 else (STING_CHAIN if priority >= 3 else STING_PERFECT)
		_sting.play()
	if preferences and not preferences.reduced:
		_title.pivot_offset = _title.size * 0.5
		_title.scale = Vector2(0.7, 0.7)
		if _punch and _punch.is_valid():
			_punch.kill()
		_punch = create_tween()
		_punch.tween_property(_title, "scale", Vector2.ONE, 0.28) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_title.scale = Vector2.ONE
	show()


func _process(_delta: float) -> void:
	if visible and Time.get_ticks_msec() >= _until:
		hide()
