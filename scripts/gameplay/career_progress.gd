extends RefCounted

const MEDALS := [
	{"id":"first_clear", "name":"First Contract", "tier":"Bronze", "metric":"clears", "goal":1,
		"detail":"Clear a demolition contract."},
	{"id":"precise", "name":"Clean Demolition", "tier":"Silver", "metric":"mastery", "goal":1,
		"detail":"Finish a contract with all three objectives."},
	{"id":"chain", "name":"Chain Reaction", "tier":"Gold", "metric":"chain", "goal":10,
		"detail":"Release ten pieces in one structural chain."},
	{"id":"site_master", "name":"Site Master", "tier":"Platinum", "metric":"perfect_sites", "goal":3,
		"detail":"Earn three stars on three different sites."},
	{"id":"foreman", "name":"Foundry Legend", "tier":"Legendary", "metric":"xp", "goal":1000,
		"detail":"Earn 1,000 career XP."},
]
const RANKS := ["Apprentice", "Heavy Operator", "Site Foreman", "Master Demolisher", "Foundry Legend"]
const RANK_XP := [0, 180, 360, 650, 1000]
const DOZER_XP := 650
const EXCAVATOR_XP := 180
const HOIST_XP := 180
const PAINT_XP := 360


static func initial(best: Dictionary) -> Dictionary:
	var past_stars := 0
	var perfect := 0
	for value: Variant in best.values():
		past_stars += int(value)
		perfect += int(int(value) == 3)
	return {"xp": past_stars * 40, "clears": best.size(), "mastery": perfect,
		"chain": 0, "perfect_sites": perfect, "records": {}, "earned": {}}


static func rank(xp: int) -> String:
	var selected := 0
	for index in range(1, RANK_XP.size()):
		if xp >= RANK_XP[index]:
			selected = index
	return RANKS[selected]


static func settle(profile: Dictionary, best: Dictionary, contract_id: String, stars: int,
		previous_best: int, facts: Dictionary) -> Dictionary:
	if stars == 0:
		return {"xp": 0, "medals": []}
	var old_xp := int(profile.xp)
	var grant := 60 + stars * 20 + 80 if previous_best == 0 else 25 + stars * 5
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
	profile.records[contract_id] = {
		"score": maxi(int(old.get("score", 0)), clampi(int(facts.get("progress", 0)), 0, 100)),
		"swings": best_swings}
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
	return {"xp": int(profile.xp) - old_xp, "medals": unlocked, "equipment": equipment}
