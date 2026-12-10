extends RefCounted

const PATH := "user://reward_settings.cfg"
var reduced := false
var vibration := false
var audio := true


func load_settings() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	reduced = config.get_value("feedback", "reduced_motion", false) == true
	vibration = config.get_value("feedback", "vibration", false) == true
	audio = config.get_value("feedback", "audio", true) == true
	AudioServer.set_bus_mute(0, not audio)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("feedback", "reduced_motion", reduced)
	config.set_value("feedback", "vibration", vibration)
	config.set_value("feedback", "audio", audio)
	config.save(PATH)
	AudioServer.set_bus_mute(0, not audio)


func pulse(duration: int) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration)
