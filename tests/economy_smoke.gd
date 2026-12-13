extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Shop := preload("res://scripts/gameplay/workshop.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	Save.override_path = Save.fixture_path("economy")
	Pref.override_path = Save.override_path + ".cfg"
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _button(board: Node, title: String) -> Button:
	for child: Button in board.find_children("*", "Button", true, false):
		if child.text == title:
			return child
	return null


func _run() -> void:
	var save := Save.new()
	check(save.open() and not save.purchase("winch", 0), "Empty wallet")
	check(not save.purchase("unknown", 0) and not save.purchase("lift", -1), "Invalid quotes")
	for stars in range(1, 4):
		var path := Save.fixture_path("path")
		var sim := Save.new(path)
		sim.open()
		var paid := 0
		var first := 0
		for i in Catalog.ORDER.size():
			var id := Catalog.SPECS[Catalog.ORDER[i]].id
			var grant := sim.settle(sim.begin(id), id, stars, {"progress":100, "swings":2})
			check(grant.status == Save.Status.APPLIED, "Offline campaign settlement")
			for item: String in Shop.ITEMS:
				var price := Shop.price(item, sim.tier(item))
				if price > 0 and price <= sim.coins() and int(sim.career().xp) >= int(Shop.ITEMS[item].xp):
					if first == 0:
						first = i + 1
					check(sim.purchase(item, sim.tier(item)), "Eligible upgrade")
					paid += price
		print("PATH ", stars, " stars, spent ", paid, " remaining ", sim.coins(), " xp ", sim.career().xp)
		check(paid == 4500 and first == 2 and sim.coins() == [300,900,2100][stars-1], "No grind needed")
		Save.remove_files(path)
	var attempt := 0
	for id in ["first_swing","cedar_house"]:
		attempt = save.begin(id)
		save.settle(attempt, id, 2, {"progress":100, "swings":2})
	# Recreate the previous schema and use the normal disk migration.
	var old := save._data.duplicate(true)
	old.version = 2
	old.erase("spent")
	old.erase("inventory")
	var payload := JSON.stringify(old)
	var writer := FileAccess.open(save._slot_path(save._slot), FileAccess.WRITE)
	writer.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
	writer.close()
	check(save.open() and save.coins() == 360 and save.best("cedar_house") == 2, "Version 2 migration")
	change_scene_to_file("res://scenes/contracts/hub_store.tscn")
	await scene_changed
	await process_frame
	var board = current_scene._board
	var quote := _button(board, "250 coins")
	check(quote != null and not quote.disabled, "Store offers first winch tier")
	quote.pressed.emit()
	check(_button(board, "Confirm   ·   250 coins") != null and board._save.coins() == 360,
		"Preview does not debit")
	_button(board, "Back to store").pressed.emit()
	check(board._save.coins() == 360, "Cancellation costs nothing")
	var stale := Save.new()
	stale.open()
	_button(board, "250 coins").pressed.emit()
	_button(board, "Confirm   ·   250 coins").pressed.emit()
	check(save.open() and save.coins() == 110 and save.tier("winch") == 1, "Buy at quoted price")
	board._buy("winch", 1)
	check(_button(board, "600 coins") == null and board._save.coins() == 110, "Receipt isolates the next tier")
	_button(board, "Back to store").pressed.emit()
	check(_button(board, "600 coins").disabled, "Cannot afford tier two")
	check(not stale.purchase("winch", 0) and stale.tier("winch") == 1, "Stale quote")
	check(save.settle(attempt, "cedar_house", 2).status == Save.Status.DUPLICATE and save.coins() == 110, "Old receipt")
	for spec in Catalog.SPECS.slice(5, 25):
		save.settle(save.begin(spec.id), spec.id, 3, {"progress":100, "swings":1})
	DirAccess.make_dir_absolute(Save.override_path + ".tmp")
	var before := save.coins()
	check(not save.purchase("lift", 0) and save.tier("lift") == 0 and save.coins() == before, "Failed write")
	DirAccess.remove_absolute(Save.override_path + ".tmp")
	for item in ["winch","return","lift","overtime","coast"]:
		check(save.purchase(item, save.tier(item)), "Purchase " + item)
	check(save.open() and save.tier("winch") == 2 and not save.purchase("winch", 2), "Tier cap")
	var pref := Pref.new()
	pref.excavator = true
	pref.bulldozer = true
	pref.coastal = true
	pref.save_settings()
	for job in ["old_garden_wall","loading_bay","clear_the_drive"]:
		paused = false
		change_scene_to_file("res://scenes/contracts/" + job + ".tscn")
		await scene_changed
		var crane = current_scene.crane
		match job:
			"old_garden_wall":
				check(is_equal_approx(crane.hoist_rate, 1.98), "Stacked hoist")
				var clock: Attempt = current_scene._attempt
				check(clock.extra_seconds == 5 and not clock.tick(25.1,0,0) and clock.tick(5,0,0), "Extended deadline")
			"loading_bay": check(is_equal_approx(crane.arm.return_rate, 1.15), "Excavator tier")
			"clear_the_drive": check(is_equal_approx(crane.dozer.lift_rate, 1.15), "Dozer tier")
	pref.tuned = false
	pref.overtime = false
	pref.save_settings()
	paused = false
	change_scene_to_file("res://scenes/contracts/old_garden_wall.tscn")
	await scene_changed
	check(is_equal_approx(current_scene.crane.hoist_rate, 1.65) and current_scene._attempt.extra_seconds == 0,
		"Turning equipment off preserves the original route")
	Save.remove_files(Save.override_path)
	DirAccess.remove_absolute(Pref.override_path)
	print("TEST %s economy_smoke checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL",checks,failures])
	quit(1 if failures else 0)
