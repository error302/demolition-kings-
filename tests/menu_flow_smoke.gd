extends SceneTree

# Startup and navigation smoke test: the studio splash must hand over to the
# main menu, the menu must offer only implemented destinations, and every hub
# entry must open the requested tab and return to the menu.

const BOOT := "res://scenes/boot/boot.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"
const HUBS := [
	["res://scenes/contracts/hub_contracts.tscn", 0, false],
	["res://scenes/contracts/hub_trophies.tscn", 1, false],
	["res://scenes/contracts/hub_store.tscn", 5, false],
	["res://scenes/contracts/hub_career.tscn", 2, false],
	["res://scenes/contracts/hub_garage.tscn", 3, false],
	["res://scenes/contracts/hub_settings.tscn", 4, false],
	["res://scenes/contracts/dispatch_briefing.tscn", 2, true],
]
const EXPECTED := ["Start career", "Daily job", "Free demolition", "Contracts", "Garage", "Store", "Career", "Trophy room", "Settings", "Play as guest"]
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")

var _fails: Array[String] = []
var _save_path := ""
var _checks := 0


func check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_fails.append(label)
	print(("  ok   " if condition else "  FAIL ") + label)


func _buttons(node: Node, found: Array[String] = []) -> Array[String]:
	for child in node.get_children():
		if child is Button:
			found.append((child as Button).text)
		_buttons(child, found)
	return found


func _initialize() -> void:
	_save_path = Save.fixture_path("menu")
	Save.override_path = _save_path
	var main: Variant = ProjectSettings.get_setting("application/run/main_scene")
	check(main == BOOT, "project starts at the studio splash")
	var boot := (load(BOOT) as PackedScene).instantiate()
	get_root().add_child(boot)
	# Boot waits for real elapsed time as well as threaded resource loading.
	# A fixed-FPS run can simulate hundreds of frames during the splash hold.
	var deadline := Time.get_ticks_msec() + 12000
	while current_scene == null and Time.get_ticks_msec() < deadline:
		await process_frame
	check(current_scene != null and boot._studio.text == "ERROR302 STUDIOS",
		"Error302 Studios splash loads the next scene")
	boot.queue_free()
	if current_scene == null:
		_report()
		return
	check(current_scene.name == "MainMenu", "splash lands on the main menu (%s)" % current_scene.name)
	var menu := current_scene
	var labels: Array[String] = []
	for button in _buttons(menu):
		labels.append(button)
	check(labels == EXPECTED, "menu offers exactly the implemented destinations %s" % [labels])
	check(labels.any(func(text: String) -> bool: return text.to_lower().contains("free")), "free demolition button is implemented")
	check(not labels.any(func(text: String) -> bool: return text.to_lower().contains("advert")), "no advertisement entry")
	var save = menu.get("_save")
	check(save != null and bool(save.open()), "menu opens the offline career save")
	var primary: Button = menu.get("_primary")
	check(primary != null and (primary.text == "Continue career" or primary.text == "Start career"),
		"primary action is continue or start career (%s)" % (primary.text if primary else "none"))
	var portrait_layout: bool = menu.get("_portrait")
	check(menu.get_window().content_scale_size == Vector2i(1080, 1600) if portrait_layout else true,
		"portrait keeps the phone reference size")
	var first := Catalog.SPECS[Catalog.ORDER[0]]
	var next := Catalog.SPECS[Catalog.ORDER[1]]
	var receipt: Dictionary = save.settle(save.begin(first.id), first.id, 2, {"progress": 100, "swings": 2})
	menu._refresh()
	check(menu._next_title.text == next.title and menu._next_detail.text.contains("160–220"),
		"dispatch follows authored order and shows the first-clear range")
	await process_frame
	for entry in HUBS:
		var path: String = entry[0]
		var scene := load(path) as PackedScene
		check(scene != null, "hub scene loads %s" % path.get_file())
		if scene == null:
			continue
		var hub := scene.instantiate()
		get_root().add_child(hub)
		await process_frame
		await process_frame
		var board = hub.get("_board")
		check(board != null, "%s builds the career board" % path.get_file())
		if board != null:
			check(bool(hub.get("exit_to_menu")), "%s returns to the menu when closed" % path.get_file())
			check(board.get("_close").text == "Main menu", "%s labels the back button" % path.get_file())
			if bool(entry[2]):
				check(receipt.status == Save.Status.APPLIED and board.is_briefing()
					and board._briefing_page._title_label.text == next.title,
					"Continue opens the next uncleared briefing after a two-star clear")
			else:
				check(board.get("_selected_tab") == int(entry[1]), "%s opens tab %d" % [path.get_file(), int(entry[1])])
				if entry[1] == 0:
					var toggle: Array = board.find_children("*", "Button", true, false).filter(
						func(b: Button) -> bool: return b.text == "Missing stars")
					check(toggle.size() == 1, "contracts offer the mastery filter")
					if toggle.size() == 1:
						toggle[0].pressed.emit()
						board._open_district("Residential")
						var titles: Array = board._list.find_children("*", "Label", true, false)
						check(board._missing and titles.any(func(l: Label) -> bool: return l.text.contains(first.title)),
							"two-star site remains available in the residential filter")
						var local_save = board._save
						local_save.settle(local_save.begin(first.id), first.id, 3, {"progress":100, "swings":1})
						board._draw_tab(0)
						titles = board._list.find_children("*", "Label", true, false)
						check(not titles.any(func(l: Label) -> bool: return l.text.contains(first.title)),
							"perfect replay removes the site from missing stars")
				board.closed.emit()
				await process_frame
				await process_frame
				check(current_scene != null and current_scene.name == "MainMenu",
					"%s back returns to the menu" % path.get_file())
		paused = false
		hub.queue_free()
		await process_frame
	_report()


func _report() -> void:
	if _fails.is_empty():
		print("MENU FLOW SMOKE PASS · %d checks" % _checks)
	else:
		print("MENU FLOW SMOKE FAIL · %d checks · %d failed" % [_checks, _fails.size()])
		for failure in _fails:
			print("  - " + failure)
	if _fails.is_empty():
		print("TEST PASS menu_flow_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL menu_flow_smoke checks=%d failures=%d" % [_checks, _fails.size()])
	Save.remove_files(_save_path)
	quit(0 if _fails.is_empty() else 1)
