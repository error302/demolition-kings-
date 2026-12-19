extends RefCounted

# Today's Job: one deterministic local contract + one modifier per effective
# date. Pure picker (date in, choice out) so fixtures can inject dates; the
# monotonic "highest" guard makes clock rollbacks harmless and forward jumps
# earn at most one bonus per effective date. No network, no streak loss.

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")

const BONUS := 60
const MODIFIERS := ["full", "clean", "par", "clock", "chain"]

# Fixtures override the calendar; the menu sets pending_site before opening
# the briefing hub so the daily contract can be briefed directly.
static var today_override := ""
static var pending_site := -1


static func today() -> String:
	return today_override if not today_override.is_empty() else Time.get_date_string_from_system()


static func effective_date(profile: Dictionary) -> String:
	var highest := str(profile.get("daily", {}).get("highest", ""))
	var now := today()
	return now if now >= highest else highest


static func eligible_sites(best: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for index in range(Catalog.SPECS.size()):
		if int(best.get(Catalog.SPECS[index].id, 0)) > 0:
			out.append(index)
	return out


static func pick(date_string: String, eligible: Array[int]) -> Dictionary:
	if eligible.is_empty():
		return {}
	var pairs: Array = []
	for index in eligible:
		var spec = Catalog.SPECS[index]
		pairs.append([index, "full"])
		pairs.append([index, "clean"])
		pairs.append([index, "par"])
		if spec.mastery_seconds > 0.0:
			pairs.append([index, "clock"])
		if spec.chain_goal > 0:
			pairs.append([index, "chain"])
	var chosen: Array = pairs[absi(date_string.hash()) % pairs.size()]
	return {"site": int(chosen[0]), "modifier": str(chosen[1])}


static func modifier_label(modifier: String) -> String:
	match modifier:
		"full":
			return "Full clear"
		"clean":
			return "Clean hands"
		"par":
			return "Inside par"
		"clock":
			return "Beat the clock"
		"chain":
			return "Big chain"
	return modifier


static func modifier_met(spec, modifier: String, facts: Dictionary) -> bool:
	match modifier:
		"full":
			return int(facts.get("progress", 0)) >= spec.mark_percent
		"clean":
			return bool(facts.get("clean", false))
		"par":
			var swings := int(facts.get("swings", 0))
			return swings > 0 and swings <= spec.par
		"clock":
			return spec.mastery_seconds > 0.0 and float(facts.get("elapsed", INF)) <= spec.mastery_seconds
		"chain":
			return spec.chain_goal > 0 and int(facts.get("cascade", 0)) >= spec.chain_goal
	return false


## Evaluates the effective date's job against a settlement. Mutates
## profile.daily (highest always advances; last/count only on completion)
## and returns the bonus coins to add inside the same transaction.
static func evaluate(profile: Dictionary, best: Dictionary, contract_id: String, stars: int, facts: Dictionary) -> int:
	var daily: Dictionary = profile.get("daily", {"last": "", "highest": "", "count": 0}).duplicate()
	var now := today()
	if now > str(daily.get("highest", "")):
		daily.highest = now
	profile.daily = daily
	if stars <= 0:
		return 0
	var effective := str(daily.highest)
	if str(daily.get("last", "")) == effective:
		return 0
	var chosen := pick(effective, eligible_sites(best))
	if chosen.is_empty():
		return 0
	var spec = Catalog.SPECS[int(chosen.site)]
	if spec.id != contract_id or not modifier_met(spec, str(chosen.modifier), facts):
		return 0
	daily.last = effective
	daily.count = mini(int(daily.get("count", 0)) + 1, 1_000_000_000)
	profile.daily = daily
	return BONUS
