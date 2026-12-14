extends SceneTree

# Free Demolition: sandbox sessions swing real physics but can never begin
# or settle an attempt, so the career save cannot move.

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")

var _failures := 0
var _checks := 0
var _path := ""


func _initialize() -> void:
	_path = Save.fixture_path("sandbox")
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
	await _ticks(30)
	return current_scene


func _run() -> void:
	var preferences := Pref.new()
	preferences.excavator = true
	preferences.bulldozer = true
	preferences.save_settings()
	var save := Save.new()
	save.open()
	save.settle(save.begin("first_swing"), "first_swing", 2, {"progress": 25, "swings": 2})
	Save.sandbox = true
	var coins0 := save.coins()
	var xp0 := int(save.career().xp)
	var best0 := save.best_all()
	var issued0 := int(save._data.issued)
	var scene = await _open("stack_yard")
	_check(scene.crane.arm == null and scene.crane.dozer == null, "Sandbox forces the crane")
	_check(scene.crane._ball.collision_layer != 0, "Sandbox ball is live")
	scene.crane.swipe_swing(1.0, 0.0)
	await _ticks(150)
	_check(scene.wall.detached_count > 0, "Sandbox swing demolishes for real")
	_check(not scene._result_saved, "Sandbox never saves a result")
	_check(scene._attempt.state == Attempt.State.ACTIVE, "Sandbox attempt never resolves")
	save.open()
	_check(save.coins() == coins0, "Sandbox coins unchanged")
	_check(int(save.career().xp) == xp0, "Sandbox XP unchanged")
	_check(_ints(save.best_all()) == _ints(best0), "Sandbox bests unchanged")
	_check(int(save._data.issued) == issued0, "Sandbox never begins an attempt")
	scene._restart()
	await scene_changed
	await _ticks(30)
	scene = current_scene
	_check(scene.wall.detached_count == 0, "Sandbox reset restores the site")
	scene.crane.swipe_swing(1.0, 0.0)
	await _ticks(10)
	_check(scene._attempt.swings == 1, "Sandbox survives reset")
	scene = await _open("cedar_house")
	for swing in range(4):
		scene.crane.swipe_swing(1.0, 0.0)
		await _ticks(45)
	_check(scene._attempt.swings >= 4, "Sandbox swings past the contract limit")
	_check(scene._attempt.state == Attempt.State.ACTIVE and not scene._result_saved,
		"Sandbox limit never finishes the attempt")
	save.open()
	_check(save.coins() == coins0 and int(save._data.issued) == issued0,
		"Save still untouched after limit abuse")
	var hub := (load("res://scenes/contracts/hub_contracts.tscn") as PackedScene).instantiate()
	get_root().add_child(hub)
	await process_frame
	await process_frame
	var board = hub.get("_board")
	_check(board != null, "Free play opens the career board")
	if board != null:
		var labels: Array = board._list.find_children("*", "Label", true, false)
		_check(labels.any(func(l: Label) -> bool: return l.text == "Free Demolition"),
			"Free play shows its own selection page")
		var buttons: Array = board.find_children("*", "Button", true, false)
		_check(buttons.any(func(b: Button) -> bool: return b.text == "Exit free play"),
			"Free play offers an exit")
		_check(buttons.filter(func(b: Button) -> bool: return b.text == "Play free").size() >= 2,
			"Free play lists sites with a play action")
	hub.queue_free()
	await process_frame
	Save.sandbox = false
	Save.remove_files(_path)
	DirAccess.remove_absolute(Pref.override_path)
	if _failures == 0:
		print("TEST PASS sandbox_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL sandbox_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _ints(values: Dictionary) -> Dictionary:
	var out := {}
	for key: String in values:
		out[key] = int(values[key])
	return out


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
