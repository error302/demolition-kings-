extends SceneTree

# Evolving menu yard: star tiers and King's Mark capstones.

const World := preload("res://scripts/ui/menu_world.gd")

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(World.yard_tier(0) == 0, "No stars, bare yard")
	_check(World.yard_tier(29) == 0, "29 stars still bare")
	_check(World.yard_tier(30) == 1, "30 stars raises the banner")
	_check(World.yard_tier(60) == 2, "60 stars raises the sign")
	_check(World.yard_tier(90) == 3, "90 stars parks the fleet")
	_check(World.mark_steps(9) == 0, "9 marks, no capstone")
	_check(World.mark_steps(10) == 1, "10 marks, one capstone")
	_check(World.mark_steps(29) == 2, "29 marks, two capstones")
	_check(World.mark_steps(30) == 3, "30 marks, three capstones")
	_check(World.mark_steps(99) == 3, "Capstones clamp at three")
	var world = World.new()
	root.add_child(world)
	await process_frame
	await process_frame
	world.set_yard(90, 30)
	_check(world.get_node("YardBanner").visible, "Banner visible at tier 3")
	_check(world.get_node("YardSign").visible, "Sign visible at tier 3")
	_check(world.get_node("YardFleet").visible, "Fleet visible at tier 3")
	_check(world.get_node("MarkStone2").visible, "Third capstone visible at 30 marks")
	world.set_yard(30, 10)
	_check(world.get_node("YardBanner").visible, "Banner visible at tier 1")
	_check(not world.get_node("YardFleet").visible, "Fleet hidden at tier 1")
	_check(world.get_node("MarkStone0").visible and not world.get_node("MarkStone1").visible,
		"Capstones follow mark steps")
	if _failures == 0:
		print("TEST PASS yard_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL yard_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
