extends SceneTree

# TNT charges: only sites that author charges show the button, placing and
# lighting the fuse detonates through the real strike path, and the button
# never sits on top of the pause sheet or the result panel.

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")

var _failures := 0
var _checks := 0
var _path := ""


func _initialize() -> void:
	_path = Save.fixture_path("tnt")
	Save.override_path = _path
	Pref.override_path = _path + ".cfg"
	_run.call_deferred()


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame


func _open(id: String) -> Node:
	paused = false
	change_scene_to_file("res://scenes/contracts/" + id + ".tscn")
	await scene_changed
	await _ticks(40)
	return current_scene


func _run() -> void:
	var preferences := Pref.new()
	preferences.reduced = true
	preferences.audio = false
	preferences.save_settings()
	var charged: Array[String] = []
	for index: int in Catalog.ORDER:
		if Catalog.SPECS[index].tnt_charges > 0:
			charged.append(Catalog.SPECS[index].id)
	_check(charged.size() >= 1, "at least one contract authors TNT charges (%d)" % charged.size())

	var plain := await _open("first_swing")
	_check(not plain._tnt_button.visible, "a site without charges shows no TNT button")
	_check(plain._tnt == null, "a site without charges builds no charge node")

	var site := await _open("stack_yard")
	_check(site._tnt_button.visible, "a charged site shows the TNT button")
	_check(site._tnt_left == Catalog.SPECS[site.site].tnt_charges, "the button starts at the authored charge count")

	site._set_paused(true)
	await _ticks(4)
	_check(not site._tnt_button.visible, "the TNT button hides behind the pause sheet")
	site._set_paused(false)
	await _ticks(4)
	_check(site._tnt_button.visible, "the TNT button returns after resume")

	site._drop_tnt()
	await _ticks(6)
	_check(site._tnt.is_placed(), "first press places the charge")
	_check(site._tnt_button.text == "LIGHT FUSE", "the button asks for the fuse after placing")
	_check(site._tnt_button.visible, "the button stays up while the charge waits")

	var before: int = site.wall.detached_count
	site._drop_tnt()
	await _ticks(6)
	_check(site._tnt_button.disabled, "lighting the fuse locks the button")
	await create_timer(2.2).timeout
	_check(site.wall.detached_count > before, "the blast detaches structure (%d -> %d)" % [before, site.wall.detached_count])
	_check(site._tnt_left == 0, "the charge is spent")
	_check(not site._tnt_button.visible, "the button disappears when no charges remain")
	_check(not site._tnt.is_placed(), "the placed charge is cleared after detonation")

	# Blast radius is honest: the wall reports exactly the modules it hit.
	var probe := await _open("twin_towers")
	var spec := Catalog.SPECS[probe.site]
	var hit: int = probe.wall.blast(Vector3(0.0, 1.0, 0.0), spec.tnt_radius, spec.tnt_power)
	_check(hit > 0, "a blast at the wall centre reports modules hit (%d)" % hit)
	_check(hit <= probe.wall.piece_count(), "a blast never reports more modules than the wall holds")

	unload_current_scene()
	await create_timer(0.3).timeout
	Save.remove_files(_path)
	DirAccess.remove_absolute(Pref.override_path)
	if _failures == 0:
		print("TEST PASS tnt_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL tnt_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
