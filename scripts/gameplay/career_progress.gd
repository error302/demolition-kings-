extends RefCounted

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")

const MEDALS := [
	{"id":"first_clear", "name":"First Contract", "tier":"Bronze", "metric":"clears", "goal":1,
		"detail":"Clear a demolition contract."},
	{"id":"precise", "name":"Clean Demolition", "tier":"Silver", "metric":"mastery", "goal":1,
		"detail":"Finish a contract with all three objectives."},
	{"id":"chain", "name":"Chain Reaction", "tier":"Gold", "metric":"chain", "goal":10,
		"detail":"Release ten pieces in one structural chain."},
	{"id":"site_master", "name":"Site Master", "tier":"Platinum", "metric":"perfect_sites", "goal":3,
		"detail":"Earn three stars on three different sites."},
	{"id":"full_house", "name":"Full House", "tier":"Platinum", "metric":"full_clears", "goal":30,
		"detail":"Demolish 100% of all 30 contracts."},
	{"id":"mark_master", "name":"King's Mark", "tier":"Legendary", "metric":"marks", "goal":30,
		"detail":"Earn the King's Mark on every contract."},
	{"id":"foreman", "name":"Foundry Legend", "tier":"Legendary", "metric":"xp", "goal":1000,
		"detail":"Earn 1,000 career XP."},
]
const RANKS := ["Apprentice", "Heavy Operator", "Site Foreman", "Master Demolisher", "Foundry Legend"]
const RANK_XP := [0, 180, 360, 650, 1000]
const DOZER_XP := 650
const EXCAVATOR_XP := 180
const HOIST_XP := 180
const PAINT_XP := 360
const HAZARD_XP := 650


static func initial(best: Dictionary) -> Dictionary:
	var past_stars := 0
	var perfect := 0
	for value: Variant in best.values():
		past_stars += int(value)
		perfect += int(int(value) == 3)
	return {"xp": past_stars * 40, "clears": best.size(), "mastery": perfect,
		"chain": 0, "perfect_sites": perfect, "full_clears": 0, "perfect_hits": 0,
		"marks": 0, "daily": {"last": "", "highest": "", "count": 0},
		"records": {}, "earned": {}}


static func rank(xp: int) -> String:
	var selected := 0
	for index in range(1, RANK_XP.size()):
		if xp >= RANK_XP[index]:
			selected = index
	return RANKS[selected]


## XP for one paid clear. Shared by settlement and the contract board so
## its reward chips always show the real numbers.
static func xp_grant(stars: int, previous_best: int) -> int:
	return 60 + stars * 20 + 80 if previous_best == 0 else 25 + stars * 5


static func settle(profile: Dictionary, best: Dictionary, contract_id: String, stars: int,
		previous_best: int, facts: Dictionary) -> Dictionary:
	if stars == 0:
		return {"xp": 0, "medals": []}
	var old_xp := int(profile.xp)
	var grant := xp_grant(stars, previous_best)
	profile.xp = mini(1_000_000_000, old_xp + grant)
	profile.clears = mini(int(profile.clears) + 1, 1_000_000_000)
	profile.mastery = mini(int(profile.mastery) + int(stars == 3), 1_000_000_000)
	profile.chain = maxi(int(profile.chain), clampi(int(facts.get("cascade", 0)), 0, 100))
	var perfect := 0
	for value: Variant in best.values():
		perfect += int(int(value) == 3)
	profile.perfect_sites = perfect
	var old: Dictionary = profile.records.get(contract_id, {})
	var swings := clampi(int(facts.get("swings", 0)), 0, 10000)
	var best_swings := int(old.get("swings", 0))
	if swings > 0:
		best_swings = mini(swings, best_swings) if best_swings > 0 else swings
	var progress := clampi(int(facts.get("progress", 0)), 0, 100)
	var spec = null
	for candidate in Catalog.SPECS:
		if candidate.id == contract_id:
			spec = candidate
	var earned_mark := spec != null and Rules.remaster_met(spec, facts)
	profile.records[contract_id] = {
		"score": maxi(int(old.get("score", 0)), progress),
		"swings": best_swings,
		"mark": bool(old.get("mark", false)) or earned_mark}
	if progress >= 100 and int(old.get("score", 0)) < 100:
		profile.full_clears = mini(int(profile.get("full_clears", 0)) + 1, 1_000_000_000)
	if bool(facts.get("precise", false)):
		profile.perfect_hits = mini(int(profile.get("perfect_hits", 0)) + 1, 1_000_000_000)
	var marks := 0
	for record: Dictionary in profile.records.values():
		marks += int(bool(record.get("mark", false)))
	profile.marks = marks
	var unlocked: Array[String] = []
	for medal in MEDALS:
		if not profile.earned.has(medal.id) and int(profile[medal.metric]) >= int(medal.goal):
			profile.earned[medal.id] = Time.get_date_string_from_system(true)
			unlocked.append(medal.id)
	var equipment: Array[String] = []
	if old_xp < DOZER_XP and profile.xp >= DOZER_XP:
		equipment.append("Bulldozer")
	if old_xp < EXCAVATOR_XP and profile.xp >= EXCAVATOR_XP:
		equipment.append("Excavator")
	if old_xp < HOIST_XP and profile.xp >= HOIST_XP:
		equipment.append("Precision Hoist")
	if old_xp < PAINT_XP and profile.xp >= PAINT_XP:
		equipment.append("Foundry Gold finish")
	if old_xp < HAZARD_XP and profile.xp >= HAZARD_XP:
		equipment.append("Hazard Stripe finish")
	return {"xp": int(profile.xp) - old_xp, "medals": unlocked, "equipment": equipment,
		"mark": bool(old.get("mark", false)) or earned_mark}
