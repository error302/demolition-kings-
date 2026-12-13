extends RefCounted

# Permanent purchases. Rates are additive percentages against the equipped base tool.
const ITEMS := {
	"winch": {"title":"Quick winch", "machine":"Crane", "stat":"hoist speed", "prices":[250, 600], "step":10, "xp":0},
	"return": {"title":"Rapid return", "machine":"Excavator", "stat":"bucket return speed", "prices":[350, 700], "step":15, "xp":180},
	"lift": {"title":"Hydraulic lift", "machine":"Bulldozer", "stat":"blade lift speed", "prices":[400, 800], "step":15, "xp":650},
	"overtime": {"title":"Extra shift", "machine":"Timed jobs", "stat":"seconds", "prices":[500], "step":5, "xp":0},
	"coast": {"title":"Coastal Works", "machine":"All machines", "stat":"finish", "prices":[900], "step":0, "xp":360},
}


static func price(id: String, tier: int) -> int:
	if not ITEMS.has(id) or tier < 0 or tier >= ITEMS[id].prices.size():
		return -1
	return ITEMS[id].prices[tier]


static func rate(id: String, tier: int) -> float:
	return 1.0 + tier * int(ITEMS[id].step) / 100.0


static func objective(text: String, seconds: float, extra: int) -> String:
	if seconds <= 0 or extra == 0:
		return text
	var limit := str(int(seconds))
	var adjusted := str(int(seconds) + extra)
	if text.contains(limit):
		return text.replace(limit, adjusted)
	return text + "  %ss limit." % adjusted
