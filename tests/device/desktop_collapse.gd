# Run in a separate desktop process per preset with -- 1 or -- 2.
extends SceneTree

func _initialize() -> void:
	var runner := preload("res://tests/device/thermal_runner.gd").new()
	runner.mode = int(OS.get_cmdline_user_args()[0])
	runner.desktop_cycles = 10
	root.add_child(runner)
