extends Node3D

const TRACKS := preload("res://assets/audio/lib_loop_tracks_loop.wav")
const WINCH := preload("res://assets/audio/lib_loop_winch_loop.wav")
const ENGINE := preload("res://assets/audio/lib_loop_engine_idle.wav")
const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")
var _tracks: AudioStreamPlayer3D
var _winch: AudioStreamPlayer3D
var _engine: AudioStreamPlayer3D
var _sounds: SoundLibrary
var _slew_cooldown := 0.0
var _beep_cooldown := 0.0


func _ready() -> void:
	_tracks = _voice(TRACKS, Vector3(0, 0.5, 3.16))
	_winch = _voice(WINCH, Vector3(0, 1.45, 3.16))
	_engine = _voice(ENGINE, Vector3(0, 0.9, 3.16))
	_engine.volume_db = -38.0
	_engine.play()
	_sounds = SoundLibrary.new()
	add_child(_sounds)


func motion(track: float, reel: float, delta: float, slew := 0.0, reverse := false) -> void:
	_update_voice(_tracks, track, delta)
	_update_voice(_winch, reel, delta)
	# Engine idle runs all the time, quieter than tracks/winch.
	_engine.volume_db = move_toward(_engine.volume_db, lerpf(-38.0, -30.0, track), delta * 20.0)
	_engine.pitch_scale = lerpf(1.0, 1.12, track)
	_slew_cooldown -= delta
	if slew > 0.3 and _slew_cooldown <= 0.0:
		_slew_cooldown = 0.7
		_sounds.play_at("slew", global_position + Vector3(0, 1.3, 0), clampf(slew, 0.3, 0.85))
	_beep_cooldown -= delta
	if reverse and _beep_cooldown <= 0.0:
		_beep_cooldown = 1.15
		_sounds.play_at("reverse_beep", global_position, 0.55)
	if reel > 0.35:
		_slew_cooldown = 0.9
		_sounds.play_at("hydraulic", global_position + Vector3(0, 1.2, 0), 0.4)
		if reel > 0.65:
			_sounds.play_at("chain_rattle", global_position + Vector3(0, 1.4, 0), 0.5)


func _voice(sample: AudioStreamWAV, point: Vector3) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	var loop := sample.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	voice.stream = loop
	voice.position = point
	voice.bus = &"Machinery"
	voice.unit_size = 7.0
	voice.volume_db = -55.0
	add_child(voice)
	return voice


func _update_voice(voice: AudioStreamPlayer3D, speed: float, delta: float) -> void:
	var audible := speed > 0.025
	if audible and not voice.playing:
		voice.play()
	voice.volume_db = move_toward(voice.volume_db, lerpf(-27, -14, speed) if audible else -55.0, delta * 135.0)
	if audible:
		voice.pitch_scale = lerpf(0.82, 1.19, speed)
	elif voice.volume_db <= -54.0 and voice.playing:
		voice.stop()
