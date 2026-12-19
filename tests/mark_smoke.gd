extends SceneTree

# King's Mark predicate, settlement integration and v3->v4 migration.

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_check_predicate()
	_check_settle()
	if _failures == 0:
		print("TEST PASS mark_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL mark_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check_predicate() -> void:
	var spec = Spec.new()
	spec.par = 2
	spec.mark_percent = 100
	_check(Rules.remaster_met(spec, {"progress": 100, "swings": 2, "clean": true}),
		"Full, clean, inside par earns the Mark")
	_check(not Rules.remaster_met(spec, {"progress": 99, "swings": 2, "clean": true}),
		"99 percent misses the Mark")
	_check(not Rules.remaster_met(spec, {"progress": 100, "swings": 2, "clean": false}),
		"Damage forfeits the Mark")
	_check(not Rules.remaster_met(spec, {"progress": 100, "swings": 3, "clean": true}),
		"Over par misses the Mark")
	_check(not Rules.remaster_met(spec, {"progress": 100, "swings": 0, "clean": true}),
		"Zero swings misses the Mark")
	spec.mark_percent = 25
	_check(Rules.remaster_met(spec, {"progress": 25, "swings": 1, "clean": true}),
		"Authored mark percent is honored")
	_check(not Rules.remaster_met(spec, {"progress": 24, "swings": 1, "clean": true}),
		"Below authored mark percent misses")


func _check_settle() -> void:
	var path := "user://mark-" + Crypto.new().generate_random_bytes(7).hex_encode()
	var save := Save.new(path)
	_check(save.open(), "Mark fixture opens a separate career")
	var attempt := save.begin("first_swing")
	var paid := save.settle(attempt, "first_swing", 3,
		{"progress": 100, "swings": 1, "cascade": 5, "clean": true, "precise": true})
	_check(paid.status == Save.Status.APPLIED, "Mark settle applies")
	_check(bool(paid.receipt.get("mark", false)), "Receipt carries the Mark")
	var profile := save.career()
	_check(bool(profile.records["first_swing"].get("mark", false)), "Record stores the Mark")
	_check(int(profile.marks) == 1, "Mark counter increments")
	_check(int(profile.full_clears) == 1, "Full-clear counter increments")
	_check(int(profile.perfect_hits) == 1, "Perfect-hit counter increments")
	var duplicate := save.settle(attempt, "first_swing", 3,
		{"progress": 100, "swings": 1, "cascade": 5, "clean": true, "precise": true})
	_check(duplicate.status == Save.Status.DUPLICATE, "Duplicate settle rejected")
	profile = save.career()
	_check(int(profile.perfect_hits) == 1, "Duplicate settle does not re-count perfect hits")
	_check(int(profile.marks) == 1, "Duplicate settle does not re-count marks")
	save.settle(save.begin("cedar_house"), "cedar_house", 3,
		{"progress": 100, "swings": 1, "clean": false})
	profile = save.career()
	_check(not bool(profile.records["cedar_house"].get("mark", false)), "Damaged clear earns no Mark")
	_check(int(profile.marks) == 1, "Mark counter unchanged by damaged clear")
	_check(int(profile.full_clears) == 2, "Full clear still counts without the Mark")
	save.settle(save.begin("loading_bay"), "loading_bay", 1,
		{"progress": 45, "swings": 1, "clean": true})
	profile = save.career()
	_check(not bool(profile.records["loading_bay"].get("mark", false)), "Partial clear earns no Mark")

	# Recreate a v3 save on disk and migrate through the normal open path.
	var coins_before := save.coins()
	var old := save._data.duplicate(true)
	old.version = 3
	old.career.erase("full_clears")
	old.career.erase("perfect_hits")
	old.career.erase("marks")
	for id: String in old.career.records:
		old.career.records[id].erase("mark")
	var payload := JSON.stringify(old)
	var writer := FileAccess.open(save._slot_path(0), FileAccess.WRITE)
	writer.store_string(JSON.stringify({"payload": payload, "sha256": payload.sha256_text()}))
	writer.close()
	DirAccess.remove_absolute(save._slot_path(1))
	_check(save.open(), "Version 3 save migrates on open")
	_check(save.coins() == coins_before, "Migration preserves the wallet")
	profile = save.career()
	_check(int(profile.full_clears) == 2, "Full clears seed from 100 percent records")
	_check(int(profile.marks) == 0, "Marks start unfilled after migration")
	_check(profile.records["first_swing"].has("mark") and not bool(profile.records["first_swing"].mark),
		"Records gain a false Mark on migration")
	_check(int(profile.perfect_hits) == 0, "Perfect hits restart at zero after migration")
	var after := save.settle(save.begin("stack_yard"), "stack_yard", 3,
		{"progress": 100, "swings": 1, "clean": true})
	_check(after.status == Save.Status.APPLIED, "Settle works after migration")
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save._slot_path(save._slot)))
	var item: Dictionary = JSON.parse_string(envelope.payload)
	_check(int(item.version) == 4, "Migrated save writes schema 4")
	_check(int(save.career().marks) == 1, "Mark earns again after migration")
	Save.remove_files(path)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
