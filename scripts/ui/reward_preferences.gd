extends RefCounted

const ORIENTATIONS := [DisplayServer.SCREEN_SENSOR, DisplayServer.SCREEN_PORTRAIT,
	DisplayServer.SCREEN_SENSOR_LANDSCAPE]

const PATH := "user://reward_settings.cfg"
var reduced := false
var vibration := false
var audio := true
var orientation := 0


func load_settings() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	reduced = config.get_value("feedback", "reduced_motion", false) == true
	vibration = config.get_value("feedback", "vibration", false) == true
	audio = config.get_value("feedback", "audio", true) == true
	orientation = clampi(int(config.get_value("display", "orientation", 0)), 0, ORIENTATIONS.size() - 1)
	AudioServer.set_bus_mute(0, not audio)
	_apply_orientation()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("feedback", "reduced_motion", reduced)
	config.set_value("feedback", "vibration", vibration)
	config.set_value("feedback", "audio", audio)
	config.set_value("display", "orientation", orientation)
	config.save(PATH)
	AudioServer.set_bus_mute(0, not audio)


func set_orientation(mode: int) -> void:
	orientation = clampi(mode, 0, ORIENTATIONS.size() - 1)
	save_settings()
	_apply_orientation()


func _apply_orientation() -> void:
	if OS.has_feature("mobile") and DisplayServer.screen_get_orientation() != ORIENTATIONS[orientation]:
		DisplayServer.screen_set_orientation(ORIENTATIONS[orientation])


func pulse(duration: int) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration)
