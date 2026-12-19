extends SceneTree

# Combo bonus: a direct-strike streak pays a small coin bonus on a cleared
# contract, is capped, and never pays on a failed attempt.

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")

var _failures := 0
var _checks := 0
var _path := ""


func _initialize() -> void:
	_path = Save.fixture_path("combo")
	Save.override_path = _path
	_run.call_deferred()


func _run() -> void:
	_check(Rules.combo_bonus(0) == 0 and Rules.combo_bonus(2) == 0, "a streak below three pays nothing")
	_check(Rules.combo_bonus(3) == 5, "three direct strikes pay the first bonus")
	_check(Rules.combo_bonus(5) == 15, "the bonus grows with the streak")
	_check(Rules.combo_bonus(12) == 50, "the bonus caps at fifty coins")
	_check(Rules.combo_bonus(100) == 50, "a long streak stays capped")

	var save := Save.new()
	save.open()
	var id := Catalog.SPECS[Catalog.ORDER[0]].id
	var attempt := save.begin(id)
	var first := save.settle(attempt, id, 3, {"progress": 100, "swings": 1, "combo": 5})
	_check(first.status == Save.Status.APPLIED, "a combo settle applies")
	_check(int(first.receipt.get("combo_bonus", 0)) == 15, "the receipt records the combo bonus")
	_check(save.coins() == Rules.reward(3, 0) + 15, "the combo bonus is added to the wallet")

	# A duplicate settle must not pay the bonus twice.
	var again := save.settle(attempt, id, 3, {"progress": 100, "swings": 1, "combo": 5})
	_check(again.status == Save.Status.DUPLICATE and save.coins() == Rules.reward(3, 0) + 15,
		"a duplicate settle cannot re-pay the combo bonus")

	# A failed attempt pays no combo bonus.
	var failed := save.settle(save.begin(id), id, 0, {"progress": 40, "swings": 9, "combo": 8})
	_check(failed.status == Save.Status.APPLIED and int(failed.receipt.get("combo_bonus", 0)) == 0,
		"a failed attempt pays no combo bonus")

	# A tampered receipt is rejected on reopen: the bad slot is skipped and
	# the previous good generation loads instead.
	var data: Dictionary = save._data.duplicate(true)
	data.receipt.combo_bonus = 999
	var payload := JSON.stringify(data)
	var writer := FileAccess.open(save._slot_path(save._slot), FileAccess.WRITE)
	writer.store_string(JSON.stringify({"payload": payload, "sha256": payload.sha256_text()}))
	writer.close()
	var reopened := Save.new()
	reopened.open()
	_check(int(reopened._data.receipt.get("combo_bonus", 0)) != 999,
		"a tampered combo bonus is rejected")
	_check(reopened.coins() <= Rules.reward(3, 0) + 15, "a tampered bonus cannot inflate the wallet")

	Save.remove_files(_path)
	if _failures == 0:
		print("TEST PASS combo_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL combo_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
