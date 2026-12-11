extends Node3D

const TRACKS := preload("res://assets/audio/crawler_tracks.wav")
const WINCH := preload("res://assets/audio/cable_winch.wav")
var _tracks: AudioStreamPlayer3D
var _winch: AudioStreamPlayer3D


func _ready() -> void:
	_tracks = _voice(TRACKS, Vector3(0, 0.5, 3.16))
	_winch = _voice(WINCH, Vector3(0, 1.45, 3.16))


func motion(track: float, reel: float, delta: float) -> void:
	_update_voice(_tracks, track, delta)
	_update_voice(_winch, reel, delta)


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
