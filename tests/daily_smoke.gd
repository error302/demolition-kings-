extends SceneTree

# Today's Job: deterministic picker, modifier predicates, one bonus per
# effective date, clock rollback/forward behavior, v4 daily migration.

const Save := preload("res://scripts/gameplay/contract_save.gd")
const DailyJob := preload("res://scripts/gameplay/daily_job.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_check_picker()
	_check_settle()
	if _failures == 0:
		print("TEST PASS daily_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL daily_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check_picker() -> void:
	var all: Array[int] = []
	for index in range(Catalog.SPECS.size()):
		all.append(index)
	var first := DailyJob.pick("2026-12-13", all)
	var second := DailyJob.pick("2026-12-13", all)
	_check(first == second, "Same date picks the same job")
	_check(DailyJob.pick("2026-12-13", []).is_empty(), "No eligible sites picks nothing")
	for day in range(1, 29):
		var chosen := DailyJob.pick("2026-12-%02d" % day, all)
		var spec = Catalog.SPECS[int(chosen.site)]
		if str(chosen.modifier) == "clock":
			_check(spec.mastery_seconds > 0.0, "Clock modifier only picks timed-mastery sites")
			break
	var chain_seen := false
	for day in range(1, 29):
		var chosen := DailyJob.pick("2026-11-%02d" % day, all)
		var spec = Catalog.SPECS[int(chosen.site)]
		if str(chosen.modifier) == "chain":
			_check(spec.chain_goal > 0, "Chain modifier only picks chain-goal sites")
			chain_seen = true
			break
	_check(chain_seen, "Chain modifier occurs across a month of picks")
	var spec = Catalog.SPECS[0]
	_check(DailyJob.modifier_met(spec, "full", {"progress": 100}), "Full modifier met at mark percent")
	_check(not DailyJob.modifier_met(spec, "clean", {"progress": 100, "clean": false}),
		"Clean modifier fails on damage")
	_check(not DailyJob.modifier_met(spec, "par", {"swings": spec.par + 1}),
		"Par modifier fails over par")


func _passing_facts(modifier: String) -> Dictionary:
	match modifier:
		"full":
			return {"progress": 100, "swings": 1, "clean": true}
		"clean":
			return {"progress": 0, "swings": 1, "clean": true}
		"par":
			return {"progress": 0, "swings": 1, "clean": false}
		"clock":
			return {"progress": 0, "swings": 1, "elapsed": 0.0}
		"chain":
			return {"progress": 0, "swings": 1, "cascade": 999}
	return {}


func _check_settle() -> void:
	DailyJob.today_override = "2026-12-13"
	var path := "user://daily-" + Crypto.new().generate_random_bytes(7).hex_encode()
	var save := Save.new(path)
	_check(save.open(), "Daily fixture opens a separate career")
	save.settle(save.begin("first_swing"), "first_swing", 3, {"progress": 100, "swings": 1})
	var profile := save.career()
	var chosen := DailyJob.pick(DailyJob.effective_date(profile), DailyJob.eligible_sites(save.best_all()))
	_check(int(chosen.site) == 0, "Daily pick is the cleared contract")
	var before := save.coins()
	var attempt := save.begin("first_swing")
	var paid := save.settle(attempt, "first_swing", 3, _passing_facts(str(chosen.modifier)))
	_check(paid.status == Save.Status.APPLIED, "Daily settle applies")
	_check(int(paid.receipt.get("daily_bonus", 0)) == DailyJob.BONUS, "Daily bonus paid once")
	_check(save.coins() == before + Rules.reward(3, 3) + DailyJob.BONUS,
		"Bonus lands inside the settlement balance")
	profile = save.career()
	_check(int(profile.daily.count) == 1 and str(profile.daily.last) == "2026-12-13",
		"Daily completion recorded")
	var duplicate := save.settle(attempt, "first_swing", 3, _passing_facts(str(chosen.modifier)))
	_check(duplicate.status == Save.Status.DUPLICATE and int(save.career().daily.count) == 1,
		"Duplicate settle does not re-pay the bonus")
	var failed := save.settle(save.begin("first_swing"), "first_swing", 3, {"progress": 0, "swings": 9})
	_check(int(failed.receipt.get("daily_bonus", 0)) == 0, "Unmet modifier pays no bonus")
	DailyJob.today_override = "2026-12-01"
	var rolled := save.settle(save.begin("first_swing"), "first_swing", 3,
		_passing_facts(str(chosen.modifier)))
	_check(int(rolled.receipt.get("daily_bonus", 0)) == 0, "Clock rollback cannot re-earn")
	_check(str(save.career().daily.highest) == "2026-12-13", "Highest date survives rollback")
	DailyJob.today_override = "2026-12-20"
	profile = save.career()
	var future := DailyJob.pick(DailyJob.effective_date(profile), DailyJob.eligible_sites(save.best_all()))
	var forward := save.settle(save.begin(main_id(int(future.site))), main_id(int(future.site)), 3,
		_passing_facts(str(future.modifier)))
	_check(int(forward.receipt.get("daily_bonus", 0)) == DailyJob.BONUS, "New effective date pays again")
	_check(int(save.career().daily.count) == 2, "Daily count advances per effective date")
	var old := save._data.duplicate(true)
	old.career.erase("daily")
	var payload := JSON.stringify(old)
	var writer := FileAccess.open(save._slot_path(0), FileAccess.WRITE)
	writer.store_string(JSON.stringify({"payload": payload, "sha256": payload.sha256_text()}))
	writer.close()
	DirAccess.remove_absolute(save._slot_path(1))
	_check(save.open() and save.career().daily is Dictionary and int(save.career().daily.count) == 0,
		"Missing daily state refills on open")
	DailyJob.today_override = ""
	Save.remove_files(path)


func main_id(site: int) -> String:
	return Catalog.SPECS[site].id


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
