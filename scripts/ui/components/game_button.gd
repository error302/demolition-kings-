extends Button

# Drop-in Button with press feedback: a quick squash on button-down, an
# elastic-back settle on release, and the shared UI confirm sound. Screens
# preload this script instead of Button.new() and set reduced from their
# preferences; do not also play ui_confirm in the pressed handler, or the
# sound doubles. Theme variation (PrimaryButton, GameButtonSpecial, ...) is
# still just theme_type_variation on the node.

const CONFIRM_SOUND := preload("res://assets/audio/lib_ui_confirm.wav")
const PRESS_SCALE := 0.96
const PRESS_SECONDS := 0.08
const RELEASE_SECONDS := 0.15

@export var reduced := false

var _player: AudioStreamPlayer
var _tween: Tween


func _init() -> void:
	_player = AudioStreamPlayer.new()
	_player.stream = CONFIRM_SOUND
	_player.bus = &"Interface"
	_player.volume_db = -8.0
	add_child(_player)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	resized.connect(_center_pivot)


func _ready() -> void:
	_center_pivot()


func _center_pivot() -> void:
	pivot_offset = size * 0.5


func _on_button_down() -> void:
	if disabled:
		return
	# AudioServer applies the Interface bus mute/volume, so this honours
	# the player's sound settings with no extra checks here.
	_player.stop()
	_player.play()
	if reduced:
		scale = Vector2.ONE
		return
	_center_pivot()
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(PRESS_SCALE, PRESS_SCALE), PRESS_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_button_up() -> void:
	if reduced:
		scale = Vector2.ONE
		return
	_center_pivot()
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, RELEASE_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
