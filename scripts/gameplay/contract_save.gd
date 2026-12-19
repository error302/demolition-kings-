extends RefCounted

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const Progress := preload("res://scripts/gameplay/career_progress.gd")
const DailyJob := preload("res://scripts/gameplay/daily_job.gd")
const PATH := "user://career"
const VERSION := 4
const Shop := preload("res://scripts/gameplay/workshop.gd")
const MAX_NUMBER := 2_000_000_000
const MAX_BYTES := 16_384

enum Status { FAILED, APPLIED, DUPLICATE, STALE }

# Fixtures point this at their own file before they load a scene, so two test
# runs never share a career.
static var override_path := ""
# Session only. A cold launch always opens the owner's career.
static var guest := false
# Session only. Free Demolition: attempts never begin/settle, so no career
# state can move. Cleared when the main menu next becomes root.
static var sandbox := false

static func profile_path(base: String) -> String:
	return base + "-guest" if guest else base

var error := ""
var notice := ""
var _path: String
var _data: Dictionary
var _slot := -1
var _loaded := false


func _init(path: String = "") -> void:
	_path = path if not path.is_empty() else profile_path(override_path if not override_path.is_empty() else PATH)


func open() -> bool:
	error = ""
	notice = ""
	_loaded = false
	_slot = -1
	_data = {"version": VERSION, "revision": 0, "issued": 0, "issued_contract": "",
		"inventory": {}, "spent": 0, "coins": 0, "best": {}, "receipt": {}, "career": Progress.initial({})}
	var unreadable := false
	for index in range(2):
		var file := _slot_path(index)
		if not FileAccess.file_exists(file):
			continue
		var item := _decode(file)
		if _integer(item.get("version"), VERSION + 1, MAX_NUMBER):
			error = "This career save needs a newer game version."
			return false
		if not _valid(item):
			unreadable = true
			continue
		if int(item.revision) > int(_data.revision):
			var old_version := int(item.version)
			if old_version == 1:
				item.career = Progress.initial(item.best)
			if old_version < VERSION:
				item.version = VERSION
				if old_version < 3:
					item.inventory = {}
					item.spent = 0
				if old_version >= 2 and item.career.has("records"):
					_fill_v4(item.career)
			_data = item
			_slot = index
	if unreadable:
		if _slot < 0:
			error = "The career save could not be read."
			return false
		notice = "Recovered the last readable career save."
	if _data.career is Dictionary and _data.career.has("records"):
		_fill_v4(_data.career)
	_loaded = true
	return true


## v4 adds per-contract marks and lifetime counters. Existing records keep
## their score/swings; full clears seed from 100% best scores (a real past
## full clear), marks start unfilled rather than invented.
func _fill_v4(career: Dictionary) -> void:
	var full := 0
	var marks := 0
	for id: String in career.records:
		var record: Dictionary = career.records[id]
		if int(record.get("score", 0)) >= 100:
			full += 1
		if bool(record.get("mark", false)):
			marks += 1
		else:
			record.mark = false
	career.full_clears = clampi(int(career.get("full_clears", full)), 0, MAX_NUMBER)
	career.perfect_hits = clampi(int(career.get("perfect_hits", 0)), 0, MAX_NUMBER)
	career.marks = marks
	var daily: Variant = career.get("daily", {})
	if not daily is Dictionary:
		daily = {}
	career.daily = {
		"last": str(daily.get("last", "")),
		"highest": str(daily.get("highest", "")),
		"count": clampi(int(daily.get("count", 0)), 0, MAX_NUMBER)}


func coins() -> int:
	return int(_data.get("coins", 0))


func best(contract_id: String) -> int:
	return int(_data.get("best", {}).get(contract_id, 0))


func best_all() -> Dictionary:
	return _data.get("best", {}).duplicate(true)


func next_uncleared_site(fallback := -1) -> int:
	for index in Catalog.ORDER:
		if best(Catalog.SPECS[index].id) == 0:
			return index
	return fallback


func career() -> Dictionary:
	return _data.get("career", Progress.initial({})).duplicate(true)


func tier(id: String) -> int:
	return int(_data.get("inventory", {}).get(id, 0))


func purchase(id: String, expected_tier: int) -> bool:
	if not _loaded or not open():
		return false
	var price := Shop.price(id, expected_tier)
	if price <= 0 or tier(id) != expected_tier:
		error = "Offer changed. Check your workshop."
		return false
	if coins() < price or int(_data.career.xp) < int(Shop.ITEMS[id].xp):
		error = "Earn more coins or XP to unlock this upgrade."
		return false
	var next := _data.duplicate(true)
	next.inventory[id] = expected_tier + 1
	next.coins = coins() - price
	# Reconcile against the last immutable reward receipt until the next settlement.
	next.spent = int(next.spent) + price
	return _commit(next)


# Keep the ordinary receipt immutable. One opt-in per winning attempt.
const RESULT_BONUS := 50


func can_offer(attempt: int) -> bool:
	return _loaded and not _data.has("bonus_since_receipt") and attempt > 0 and int(_data.issued) == attempt \
		and int(_data.receipt.get("attempt", 0)) == attempt and int(_data.receipt.get("stars", 0)) > 0 \
		and int(_data.get("offer", {}).get("attempt", 0)) < attempt


func reserve_bonus(attempt: int) -> String:
	if not _loaded or not open() or not can_offer(attempt):
		return ""
	var token := Crypto.new().generate_random_bytes(16).hex_encode()
	var next := _data.duplicate(true)
	next.offer = {"attempt": attempt, "placement": "result", "token": token, "paid": false}
	return token if _commit(next) else ""


func credit_bonus(token: String, amount: int) -> bool:
	if token.is_empty() or amount != RESULT_BONUS or not _loaded or not open():
		return false
	var offer: Dictionary = _data.get("offer", {})
	if offer.get("token") != token or offer.paid:
		return false
	var next := _data.duplicate(true)
	next.offer.paid = true
	next.coins = coins() + RESULT_BONUS
	next.bonus_since_receipt = RESULT_BONUS
	return _commit(next)


func begin(contract_id: String) -> int:
	if not _loaded or not Catalog.has_id(contract_id) or not open():
		return 0
	var next := _data.duplicate(true)
	next.issued = int(next.issued) + 1
	next.issued_contract = contract_id
	return int(next.issued) if _commit(next) else 0


func settle(attempt_id: int, contract_id: String, stars: int, facts: Dictionary = {}) -> Dictionary:
	if not _loaded or not Catalog.has_id(contract_id) or stars < 0 or stars > 3 or not open():
		return {"status": Status.FAILED}
	var previous_receipt: Dictionary = _data.receipt
	if not previous_receipt.is_empty() and int(previous_receipt.attempt) == attempt_id:
		if previous_receipt.contract != contract_id or int(previous_receipt.stars) != stars:
			return {"status": Status.STALE}
		return {"status": Status.DUPLICATE, "receipt": previous_receipt.duplicate()}
	if attempt_id <= 0 or attempt_id != int(_data.issued) or contract_id != _data.issued_contract:
		return {"status": Status.STALE}

	var next := _data.duplicate(true)
	var old_best := best(contract_id)
	var new_best := maxi(old_best, stars)
	var award := Rules.reward(stars, old_best)
	next.coins = coins() + award
	var daily_bonus := DailyJob.evaluate(next.career, _data.get("best", {}), contract_id, stars, facts)
	next.coins += daily_bonus
	# A direct-strike streak pays a small bonus on a cleared contract only.
	var combo_bonus := Rules.combo_bonus(int(facts.get("combo", 0))) if stars > 0 else 0
	next.coins += combo_bonus
	next.spent = 0
	next.erase("bonus_since_receipt")
	if new_best > 0:
		next.best[contract_id] = new_best
	next.receipt = {"attempt": attempt_id, "contract": contract_id, "stars": stars,
		"earned": award, "daily_bonus": daily_bonus, "combo_bonus": combo_bonus, "best": new_best,
		"improved": new_best > old_best, "balance": next.coins}
	next.receipt.merge(Progress.settle(next.career, next.best, contract_id, stars, old_best, facts))
	if not _commit(next):
		return {"status": Status.FAILED}
	return {"status": Status.APPLIED, "receipt": next.receipt.duplicate()}


func _commit(next: Dictionary) -> bool:
	error = "Career could not be saved. Check storage and try again."
	next.revision = int(_data.revision) + 1
	if not _valid(next):
		return false
	var temp := _path + ".tmp"
	var writer := FileAccess.open(temp, FileAccess.WRITE)
	if writer == null:
		return false
	var payload := JSON.stringify(next)
	writer.store_string(JSON.stringify({"payload": payload, "sha256": payload.sha256_text()}))
	writer.flush()
	var status := writer.get_error()
	writer.close()
	if status != OK or int(_decode(temp).get("revision", -1)) != int(next.revision):
		return false
	# Only replace the inactive slot. The previous good generation remains readable.
	var destination_index := 1 if _slot == 0 else 0
	var destination := _slot_path(destination_index)
	if FileAccess.file_exists(destination) and DirAccess.remove_absolute(destination) != OK:
		return false
	if DirAccess.rename_absolute(temp, destination) != OK:
		return false
	_slot = destination_index
	_data = next
	error = ""
	return true


static func fixture_path(name: String) -> String:
	return "user://test-%s-%s" % [name, Crypto.new().generate_random_bytes(6).hex_encode()]


static func remove_files(path: String) -> void:
	for suffix: String in [".0.json", ".1.json", ".tmp"]:
		var file: String = path + suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


func _slot_path(index: int) -> String:
	return "%s.%d.json" % [_path, index]


func _decode(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var envelope: Variant = parser.data
	if not envelope is Dictionary or not envelope.get("payload") is String:
		return {}
	var payload: String = envelope.payload
	if payload.sha256_text() != envelope.get("sha256"):
		return {}
	if parser.parse(payload) != OK:
		return {}
	var item: Variant = parser.data
	return item if item is Dictionary else {}


func _valid(item: Dictionary) -> bool:
	if not _integer(item.get("version"), 1, VERSION) or not _integer(item.get("revision"), 1, MAX_NUMBER):
		return false
	if not _integer(item.get("issued"), 1, int(item.revision)) or not Catalog.has_id(item.get("issued_contract")):
		return false
	if not _integer(item.get("coins"), 0, MAX_NUMBER) or not item.get("best") is Dictionary or not item.get("receipt") is Dictionary:
		return false
	for key: String in item.best:
		if not Catalog.has_id(key) or not _integer(item.best[key], 1, 3):
			return false
	if int(item.version) >= 2:
		if not item.get("career") is Dictionary:
			return false
		var stats: Dictionary = item.career
		for field: String in ["xp", "clears", "mastery", "chain", "perfect_sites"]:
			if not _integer(stats.get(field), 0, MAX_NUMBER):
				return false
		if not stats.get("records") is Dictionary or not stats.get("earned") is Dictionary:
			return false
		for id: String in stats.records:
			var record: Variant = stats.records[id]
			if not Catalog.has_id(id) or not record is Dictionary or not _integer(record.get("score"), 0, 100) \
					or not _integer(record.get("swings"), 0, 10000) \
					or (record.has("mark") and not (record.get("mark") is bool)):
				return false
		if int(item.version) >= 4:
			for field: String in ["full_clears", "perfect_hits", "marks"]:
				if not _integer(stats.get(field), 0, MAX_NUMBER):
					return false
			var daily: Variant = stats.get("daily", {})
			if not daily is Dictionary or not (daily.get("last", "") is String) \
					or not (daily.get("highest", "") is String) \
					or not _integer(daily.get("count", 0), 0, MAX_NUMBER):
				return false
		for medal: Dictionary in Progress.MEDALS:
			if stats.earned.has(medal.id) and not stats.earned[medal.id] is String:
				return false
	var balance := int(item.coins)
	if int(item.version) >= 3:
		if not item.get("inventory") is Dictionary or not _integer(item.get("spent"), 0, MAX_NUMBER):
			return false
		var total := 0
		for id: String in item.inventory:
			if not Shop.ITEMS.has(id) or not _integer(item.inventory[id], 1, Shop.ITEMS[id].prices.size()):
				return false
			if int(item.career.xp) < int(Shop.ITEMS[id].xp):
				return false
			for index in int(item.inventory[id]):
				total += Shop.price(id, index)
		if int(item.spent) > total:
			return false
		balance += int(item.spent)
	var receipt: Dictionary = item.receipt
	if receipt.is_empty():
		return not item.has("offer") and not item.has("bonus_since_receipt") \
			and balance == 0 and item.best.is_empty() and item.get("inventory", {}).is_empty()
	if item.has("offer"):
		var offer: Variant = item.offer
		if not offer is Dictionary or offer.get("placement") != "result" or not offer.get("paid") is bool \
				or not offer.get("token") is String or offer.token.length() != 32 or not offer.token.is_valid_hex_number() \
				or not _integer(offer.get("attempt"), 1, int(item.issued)):
			return false
	if item.has("bonus_since_receipt"):
		if not item.get("offer", {}).get("paid", false) or not _integer(item.bonus_since_receipt, RESULT_BONUS, RESULT_BONUS):
			return false
		balance -= RESULT_BONUS
		if balance < 0:
			return false
	var contract_id: Variant = receipt.get("contract")
	if receipt.has("combo_bonus") and not _integer(receipt.combo_bonus, 0, Rules.combo_bonus(100)):
		return false
	return Catalog.has_id(contract_id) and _integer(receipt.get("attempt"), 1, int(item.issued)) \
		and _integer(receipt.get("stars"), 0, 3) and _integer(receipt.get("earned"), 0, Rules.reward(3, 0)) \
		and _integer(receipt.get("best"), int(receipt.stars), 3) \
		and int(receipt.best) == int(item.best.get(contract_id, 0)) \
		and receipt.get("improved") is bool and _integer(receipt.get("balance"), balance, balance)


func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	if not value is int and not value is float:
		return false
	return is_finite(value) and value == floorf(value) and value >= minimum and value <= maximum
