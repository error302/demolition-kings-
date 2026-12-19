extends RefCounted

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")


static func percent(weight: int, total: int) -> int:
	return clampi(floori(weight * 100.0 / total), 0, 100) if total > 0 else 0


static func objective_met(site: int, weight: int, total: int) -> bool:
	return total > 0 and weight * 100 >= total * Catalog.SPECS[site].target_percent


static func precise(site: int, hits: Array) -> bool:
	var spec := Catalog.SPECS[site]
	if spec.required_hits.is_empty():
		return false
	if spec.any_required_hit:
		return hits.size() == 1 and hits[0] in spec.required_hits
	return hits.size() == spec.required_hits.size() and spec.required_hits.all(
		func(id: StringName) -> bool: return id in hits)


static func mastery_met(spec: Spec, swings: int, hits: Array, facts: Dictionary) -> bool:
	if swings <= 0 or swings > spec.mastery_par or (spec.require_preservation and facts.get("breach", false)):
		return false
	match spec.mastery:
		Spec.Mastery.DIRECT_PATTERN: return precise(Catalog.SPECS.find(spec), hits)
		Spec.Mastery.CHAIN: return int(facts.get("cascade", 0)) >= spec.chain_goal
		Spec.Mastery.PRESERVE: return not facts.get("breach", false)
		Spec.Mastery.TIME: return float(facts.get("elapsed", INF)) <= spec.mastery_seconds
		Spec.Mastery.SALVAGE: return bool(facts.get("recovered", false))
	return false


## King's Mark: the contract's full demolition mark, nothing protected
## damaged or breached, inside the ordinary swing par. Orthogonal to stars:
## it can be earned without mastery and missed while holding three stars.
static func remaster_met(spec: Spec, facts: Dictionary) -> bool:
	var swings := int(facts.get("swings", 0))
	return swings > 0 and swings <= spec.par and bool(facts.get("clean", false)) \
		and int(facts.get("progress", 0)) >= spec.mark_percent


static func stars(site: int, swings: int, mastery := true) -> int:
	if swings <= 0 or swings > Catalog.SPECS[site].par:
		return 1
	return 3 if mastery else 2


## Coin bonus for the best direct-strike streak reached in one attempt.
## A streak only pays from three hits up, and it is capped so a long chain
## cannot out-earn the contract itself.
static func combo_bonus(combo: int) -> int:
	if combo < 3:
		return 0
	return mini(50, 5 * (combo - 2))


static func reward(stars_earned: int, previous_best: int) -> int:
	if stars_earned == 0:
		return 0
	var ordinary := 100 + 20 * stars_earned
	var coins := ordinary + 40 if previous_best == 0 else roundi(ordinary * 0.40)
	if stars_earned == 3 and previous_best < 3:
		coins += 20
	return coins
