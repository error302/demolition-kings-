extends RefCounted

const ORIENTATIONS := [DisplayServer.SCREEN_SENSOR, DisplayServer.SCREEN_PORTRAIT,
	DisplayServer.SCREEN_SENSOR_LANDSCAPE, DisplayServer.SCREEN_REVERSE_LANDSCAPE]

const PATH := "user://reward_settings.cfg"
static var override_path := ""
enum Quality { AUTO, LOW, MEDIUM }
const FPS := [0, 30, 60]
var quality := Quality.AUTO
var frame_limit := 0
var large_hud := false
var low := false
var reduced := false
var vibration := false
var haptic_intensity := 0
var audio := true
var music := true
var sound_effects := true
var music_volume := 1.0
var sfx_volume := 1.0
# Authored bus levels, captured once so the volume sliders attenuate from
# the mix in default_bus_layout.tres instead of replacing it.
static var _base_volume: Dictionary = {}
var camera_shake := true
var orientation := 2
var left_handed := false
var foundry_gold := true
var coastal := false
var hazard := false
var overtime := true
var tuned := true
var bulldozer := false
var excavator := false
var precision_hoist := true


const Save := preload("res://scripts/gameplay/contract_save.gd")

func _base() -> String:
	return override_path if not override_path.is_empty() else PATH


func load_settings() -> void:
	var config := ConfigFile.new()
	var path := Save.profile_path(_base())
	config.load(path if FileAccess.file_exists(path) else _base())
	quality = clampi(int(config.get_value("display", "quality", 0)), 0, 2) as Quality
	frame_limit = clampi(int(config.get_value("display", "frame_limit", 0)), 0, FPS.size()-1)
	large_hud = config.get_value("display", "large_hud", false) == true
	reduced = config.get_value("feedback", "reduced_motion", false) == true
	vibration = config.get_value("feedback", "vibration", false) == true
	haptic_intensity = clampi(int(config.get_value("feedback", "haptic_intensity", 2 if vibration else 0)), 0, 2)
	vibration = haptic_intensity > 0
	audio = config.get_value("feedback", "audio", true) == true
	music = config.get_value("feedback", "music", true) == true
	sound_effects = config.get_value("feedback", "sound_effects", true) == true
	music_volume = clampf(float(config.get_value("feedback", "music_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("feedback", "sfx_volume", 1.0)), 0.0, 1.0)
	camera_shake = config.get_value("feedback", "camera_shake", true) == true
	foundry_gold = config.get_value("equipment", "foundry_gold", true) == true
	coastal = config.get_value("equipment", "coastal", false) == true
	hazard = config.get_value("equipment", "hazard", false) == true
	overtime = config.get_value("equipment", "overtime", true) == true
	tuned = config.get_value("equipment", "tuned", true) == true
	bulldozer = config.get_value("equipment", "bulldozer", false) == true
	excavator = config.get_value("equipment", "excavator", false) == true
	precision_hoist = config.get_value("equipment", "precision_hoist", true) == true
	orientation = clampi(int(config.get_value("display", "orientation", 2)), 0, ORIENTATIONS.size() - 1)
	left_handed = config.get_value("controls", "left_handed", false) == true
	_apply_audio()
	_apply_orientation()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "quality", quality)
	config.set_value("display", "frame_limit", frame_limit)
	config.set_value("display", "large_hud", large_hud)
	config.set_value("feedback", "reduced_motion", reduced)
	config.set_value("feedback", "vibration", vibration)
	config.set_value("feedback", "haptic_intensity", haptic_intensity)
	config.set_value("feedback", "audio", audio)
	config.set_value("feedback", "music", music)
	config.set_value("feedback", "sound_effects", sound_effects)
	config.set_value("feedback", "music_volume", music_volume)
	config.set_value("feedback", "sfx_volume", sfx_volume)
	config.set_value("feedback", "camera_shake", camera_shake)
	config.set_value("display", "orientation", orientation)
	config.set_value("controls", "left_handed", left_handed)
	config.set_value("equipment", "foundry_gold", foundry_gold)
	config.set_value("equipment", "coastal", coastal)
	config.set_value("equipment", "hazard", hazard)
	config.set_value("equipment", "overtime", overtime)
	config.set_value("equipment", "tuned", tuned)
	config.set_value("equipment", "bulldozer", bulldozer)
	config.set_value("equipment", "excavator", excavator)
	config.set_value("equipment", "precision_hoist", precision_hoist)
	config.save(Save.profile_path(_base()))
	_apply_audio()


static func use_low(mode: int, ram_bytes: int) -> bool:
	return mode == Quality.LOW or (mode == Quality.AUTO and ram_bytes > 0 and ram_bytes <= 4096 * 1024 * 1024)


func apply_graphics(viewport: Viewport) -> void:
	low = use_low(quality, int(OS.get_memory_info().get("physical", 0)))
	if DisplayServer.get_name() != "headless":
		viewport.scaling_3d_scale = 0.75 if low else 1.0
		if OS.has_feature("pc"):
			viewport.msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
		Engine.max_fps = FPS[frame_limit] if frame_limit else (30 if low else 60)


func _apply_audio() -> void:
	AudioServer.set_bus_mute(0, not audio)
	var music_index := AudioServer.get_bus_index(&"Music")
	AudioServer.set_bus_mute(music_index, not music)
	_apply_level(music_index, music_volume)
	for bus in [&"Machinery", &"Destruction", &"Environment", &"Interface", &"Achievement"]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, not sound_effects)
		_apply_level(index, sfx_volume)


func _apply_level(index: int, volume: float) -> void:
	if index < 0:
		return
	if not _base_volume.has(index):
		_base_volume[index] = AudioServer.get_bus_volume_db(index)
	AudioServer.set_bus_volume_db(index, float(_base_volume[index]) + linear_to_db(maxf(volume, 0.0001)))


func set_orientation(mode: int) -> void:
	orientation = clampi(mode, 0, ORIENTATIONS.size() - 1)
	save_settings()
	_apply_orientation()


func _apply_orientation() -> void:
	if OS.has_feature("mobile") and DisplayServer.screen_get_orientation() != ORIENTATIONS[orientation]:
		DisplayServer.screen_set_orientation(ORIENTATIONS[orientation])


func set_vibration_level(level: int) -> void:
	haptic_intensity = clampi(level, 0, 2)
	vibration = haptic_intensity > 0


func pulse(duration: int) -> void:
	if haptic_intensity > 0 and OS.has_feature("mobile"):
		var scaled := duration if haptic_intensity == 2 else maxi(1, roundi(duration * 0.55))
		Input.vibrate_handheld(scaled)
