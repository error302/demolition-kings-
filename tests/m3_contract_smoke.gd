extends SceneTree

const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Progress := preload("res://scripts/gameplay/career_progress.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const FIRST := "first_swing"
const BRIDGE := "loading_bay"

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_check_attempt()
	_check_constraints()
	_check_save()
	_check_all_medals()
	if _failures == 0:
		print("TEST PASS m3_contract_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL m3_contract_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check_attempt() -> void:
	var attempt := Attempt.new()
	_check(attempt.start(1, 0) and not attempt.start(2, 0), "Attempt starts once")
	attempt.record_swing()
	_check(not attempt.update_progress(2499, 10000) and attempt.progress == 24, "Near-target progress does not round into success")
	_check(attempt.update_progress(8, 32), "Objective locks the attempt into resolving")
	attempt.paused = true
	_check(not attempt.tick(7.0, 0, 0), "Pause freezes the settle timer")
	attempt.paused = false
	_check(not attempt.tick(2.0, 1, 0) and not attempt.abort(), "Queued pieces block settlement and active-abort actions")
	_check(attempt.tick(0.1, 0, 0, [&"Panel_0_0"]) and attempt.stars == 3, "Drained collapse earns mastery for one swing")
	_check(not attempt.tick(8.0, 0, 0), "A result emits once")
	var imprecise := Attempt.new()
	imprecise.start(4, 1)
	imprecise.record_swing()
	imprecise.update_progress(13, 13)
	_check(imprecise.tick(2.0, 0, 0, [&"LeftSupport"]) and imprecise.stars == 2,
		"Bridge requires both direct support hits for the precision star")
	var blocked := Attempt.new()
	blocked.start(2, 2)
	blocked.update_progress(37, 37)
	_check(blocked.tick(5.0, 1, 0) and blocked.outcome == Attempt.Outcome.UNSETTLED and blocked.stars == 0,
		"Hard cap exits an undrained collapse without payout")
	var aborted := Attempt.new()
	aborted.start(3, 1)
	_check(aborted.abort() and not aborted.abort() and aborted.stars == 0, "Ending an attempt yields one uncredited result")


func _check_constraints() -> void:
	var lane := Attempt.new()
	lane.start(1, 4)
	lane.record_swing()
	lane.update_progress(10, 10)
	_check(lane.tick(2.0, 0, 0, [&"BarrierKey"], {"breach": true}) and lane.stars == 2,
		"Service Lane breach removes the protection star but preserves the completed job")
	var court := Attempt.new()
	court.start(2, 12)
	court.record_swing()
	court.record_swing()
	court.update_progress(10, 10)
	_check(court.tick(2.0, 0, 0, [], {"cascade": 5, "breach": true}) and court.stars == 2,
		"Courtyard House needs both the full chain and the protected fountain for mastery")
	var clearance := Attempt.new()
	clearance.start(3, 14)
	clearance.record_swing()
	_check(not clearance.update_progress(9, 9) and clearance.update_progress(9, 9, false, true),
		"Clear the Drive requires verified clearance after all pieces are detached")
	var house := Attempt.new()
	house.start(1, 3)
	for swing in range(3):
		house.record_swing()
	_check(not house.tick(4.9, 1, 0)
		and house.tick(0.2, 0, 0) and house.outcome == Attempt.Outcome.LIMIT,
		"Cedar House waits for the last swing to settle before a limit failure")
	var gates := Attempt.new()
	gates.start(1, 17)
	for swing in range(3):
		gates.record_swing()
	gates.update_progress(27, 40)
	_check(not gates.tick(5.0, 0, 1) and gates.tick(0.1, 0, 0)
		and gates.outcome == Attempt.Outcome.LIMIT and gates.stars == 0,
		"Three Swings awards nothing after three releases if a gate remains standing")
	var spec := Catalog.SPECS[4]
	spec.time_limit = 2.0
	var timed := Attempt.new()
	timed.start(1, 4)
	timed.paused = true
	_check(not timed.tick(5, 0, 0) and is_zero_approx(timed.elapsed), "Pause freezes a timed job")
	timed.paused = false
	_check(not timed.tick(1.5, 0, 0) and timed.tick(0.5, 0, 0)
		and timed.outcome == Attempt.Outcome.LIMIT, "Timed job expires at its configured deadline")
	spec.time_limit = 0.0
	var original := spec.category
	spec.category = Spec.Category.SALVAGE
	var salvage := Attempt.new()
	salvage.start(1, 4)
	_check(not salvage.update_progress(10, 10) and salvage.update_progress(10, 10, true),
		"Salvage primary requires physical recovery as well as its destruction target")
	spec.category = original


func _check_save() -> void:
	var path := "user://m3-test-" + Crypto.new().generate_random_bytes(7).hex_encode()
	var save := Save.new(path)
	_check(save.open() and save.coins() == 0, "Fresh offline career starts at zero")
	var first := save.begin(FIRST)
	var paid := save.settle(first, FIRST, 3, {"progress": 50, "swings": 1, "cascade": 10})
	_check(save.career().xp == 200 and save.career().earned.size() == 3
		and save.career().records[FIRST].score == 50 and "Precision Hoist" in paid.receipt.equipment,
		"XP, medals, equipment and personal best settle with the coin receipt")
	_check(paid.get("status") == Save.Status.APPLIED and paid.get("receipt", {}).get("earned") == 220
		and save.coins() == 220 and save.best(FIRST) == 3, "First mastery earns 220 and records best stars")
	var duplicate := save.settle(first, FIRST, 3)
	_check(duplicate.get("status") == Save.Status.DUPLICATE and save.coins() == 220
		and save.career().xp == 200 and save.career().earned.size() == 3, "Duplicate callback leaves balance unchanged")
	_check(save.settle(first, FIRST, 1).get("status") == Save.Status.STALE, "An attempt cannot replace its original result")
	var relaunch := Save.new(path)
	_check(relaunch.open() and relaunch.coins() == 220 and relaunch.settle(first, FIRST, 3).get("status") == Save.Status.DUPLICATE,
		"Reopen preserves wallet and deduplicates the same attempt")
	var replay := relaunch.begin(FIRST)
	var earned := relaunch.settle(replay, FIRST, 3)
	_check(replay > first and earned.get("receipt", {}).get("earned") == 64 and relaunch.coins() == 284,
		"New replay earns 64 without repeating first-clear or mastery")
	_check(save.settle(first, FIRST, 3).get("status") == Save.Status.STALE and save.coins() == 284,
		"Stale service reloads and cannot overwrite newer progress")
	var abandoned := relaunch.begin(BRIDGE)
	relaunch.settle(abandoned, BRIDGE, 0)
	_check(relaunch.coins() == 284 and relaunch.best(BRIDGE) == 0, "An aborted contract grants no coins or stars")
	var attempt := relaunch.begin(BRIDGE)
	_check(relaunch.settle(attempt, FIRST, 3).get("status") == Save.Status.STALE, "Attempt is bound to its contract")
	DirAccess.make_dir_absolute(path + ".tmp")
	_check(relaunch.settle(attempt, BRIDGE, 1).get("status") == Save.Status.FAILED and relaunch.coins() == 284,
		"Blocked staging path cannot mutate the balance")
	DirAccess.remove_absolute(path + ".tmp")
	_check(relaunch.settle(attempt, BRIDGE, 1).get("status") == Save.Status.APPLIED and relaunch.coins() == 444,
		"Retrying failed write succeeds exactly once")
	var partial := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	partial.store_string("{uncommitted")
	partial.close()
	_check(relaunch.open() and relaunch.coins() == 444, "Uncommitted staging data is ignored on launch")
	var newer := "1" if _revision(path + ".1.json") > _revision(path + ".0.json") else "0"
	var bad := FileAccess.open(path + "." + newer + ".json", FileAccess.WRITE)
	bad.store_string("{truncated")
	bad.close()
	_check(relaunch.open() and relaunch.coins() == 284 and relaunch.career().xp == 240 and not relaunch.notice.is_empty(), "Corrupt latest slot falls back with a notice")
	var future := FileAccess.open(path + "." + newer + ".json", FileAccess.WRITE)
	var payload := JSON.stringify({"version": Save.VERSION + 1})
	future.store_string(JSON.stringify({"payload": payload, "sha256": payload.sha256_text()}))
	future.close()
	_check(not relaunch.open() and relaunch.begin(FIRST) == 0, "Future save schema blocks writes")
	for suffix: String in [".0.json", ".1.json", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)


func _check_all_medals() -> void:
	var path := "user://m3-medals-" + Crypto.new().generate_random_bytes(7).hex_encode()
	var save := Save.new(path)
	_check(save.open(), "Medal fixture opens a separate career")
	for contract: String in [FIRST, BRIDGE, "stack_yard"]:
		var attempt := save.begin(contract)
		var reward := save.settle(attempt, contract, 3, {"progress": 100, "swings": 1, "cascade": 10})
		_check(reward.status == Save.Status.APPLIED, "Distinct contract pays once")
	for index in range(10):
		save.settle(save.begin(FIRST), FIRST, 3)
	for spec in Catalog.SPECS:
		save.settle(save.begin(spec.id), spec.id, 3,
			{"progress": 100, "swings": 1, "cascade": 10, "clean": true})
	var profile := save.career()
	_check(profile.xp >= 1000 and Progress.rank(int(profile.xp)) == "Foundry Legend"
		and profile.perfect_sites >= 3 and profile.earned.size() == Progress.MEDALS.size(),
		"All medal tiers and the top rank unlock through settled contracts")
	for medal: Dictionary in Progress.MEDALS:
		var date: String = profile.earned.get(medal.id, "")
		_check(date.length() == 10, "%s stores its own award date" % medal.tier)
	for suffix: String in [".0.json", ".1.json", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)


func _revision(path: String) -> int:
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var item: Dictionary = JSON.parse_string(envelope.payload)
	return int(item.revision)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
