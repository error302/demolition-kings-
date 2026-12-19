extends PanelContainer

# Gameplay callout: a chunky, tilted, outlined word that punches in on a
# qualified hit or achievement. Deliberately louder than the rest of the UI —
# it is the one place the game is allowed to shout.

const MEDAL_CUE := preload("res://assets/audio/contract_clear.wav")
const STING_PERFECT := preload("res://assets/audio/lib_achievement_perfect.wav")
const STING_CHAIN := preload("res://assets/audio/lib_achievement_chain.wav")
const STING_MAJOR := preload("res://assets/audio/lib_achievement_major.wav")

const GOLD := Color("#FFD43B")
const INK := Color("#132138")
const TILT := -0.035

var preferences: RefCounted
var _player := AnimationPlayer.new()
var _shine := Control.new()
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
	rotation = TILT
	pivot_offset = Vector2(335, 60)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#1B3A5CF2")
	plate.border_color = GOLD
	plate.border_width_left = 3
	plate.border_width_right = 3
	plate.border_width_top = 3
	plate.border_width_bottom = 7
	plate.set_corner_radius_all(22)
	plate.content_margin_left = 30
	plate.content_margin_right = 30
	plate.content_margin_top = 10
	plate.content_margin_bottom = 14
	plate.shadow_color = Color(0, 0, 0, 0.45)
	plate.shadow_size = 10
	plate.shadow_offset = Vector2(0, 5)
	add_theme_stylebox_override("panel", plate)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	_icon.custom_minimum_size = Vector2(64, 64)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -4)
	row.add_child(words)
	_title.theme_type_variation = &"Display"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 50)
	_title.add_theme_color_override("font_color", GOLD)
	_title.add_theme_color_override("font_outline_color", INK)
	_title.add_theme_constant_override("outline_size", 14)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_title.add_theme_constant_override("shadow_offset_y", 4)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_copy.add_theme_font_size_override("font_size", 22)
	_copy.add_theme_color_override("font_color", Color("#FFF5DF"))
	_copy.add_theme_color_override("font_outline_color", INK)
	_copy.add_theme_constant_override("outline_size", 6)
	_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_title)
	words.add_child(_copy)
	# A clipped strip over the plate so the shine sweep never spills outside.
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.clip_contents = true
	add_child(_shine)
	resized.connect(_fit_shine)
	_sweep.name = "Sweep"
	_sweep.color = Color(1, 1, 1, 0.09)
	_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.add_child(_sweep)
	_sweep.size = Vector2(38, 220)
	_sweep.rotation = 0.3
	add_child(_player)
	_player.root_node = NodePath("..")
	var sweep := Animation.new()
	sweep.length = 0.52
	var track := sweep.add_track(Animation.TYPE_VALUE)
	sweep.track_set_path(track, NodePath("Sweep:position"))
	sweep.track_insert_key(track, 0.0, Vector2(-90, -40))
	sweep.track_insert_key(track, 0.52, Vector2(760, -40))
	var library := AnimationLibrary.new()
	library.add_animation(&"sweep", sweep)
	_player.add_animation_library(&"", library)
	_voice.stream = MEDAL_CUE
	_voice.bus = &"Achievement"
	add_child(_voice)
	_sting.bus = &"Achievement"
	add_child(_sting)
	hide()


func _fit_shine() -> void:
	if is_instance_valid(_shine):
		_shine.position = Vector2.ZERO
		_shine.size = size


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
	show()
	if preferences and not preferences.reduced:
		_punch_in()
	else:
		scale = Vector2.ONE


func _punch_in() -> void:
	if _punch and _punch.is_valid():
		_punch.kill()
	# Overshoot: snap small and tilted, then pop past full size and settle.
	scale = Vector2(0.55, 0.55)
	rotation = TILT - 0.10
	_punch = create_tween().set_parallel(true)
	_punch.tween_property(self, "scale", Vector2.ONE, 0.34) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_punch.tween_property(self, "rotation", TILT, 0.30) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_punch.tween_property(_title, "modulate", Color(1.6, 1.35, 0.9, 1), 0.06)
	_punch.tween_property(_title, "modulate", Color.WHITE, 0.26).set_delay(0.08)


func _process(_delta: float) -> void:
	if not visible:
		return
	if Time.get_ticks_msec() >= _until:
		hide()
