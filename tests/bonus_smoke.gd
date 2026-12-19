extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Ads := preload("res://scripts/gameplay/ad_service.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")

class FakeAdProvider:
	extends Ads.NullAdProvider
	var token := ""
	func load_result() -> void:
		loaded.emit(true)
	func show_result(value: String) -> void:
		token = value

var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)


func _initialize() -> void:
	Save.override_path = Save.fixture_path("bonus")
	Pref.override_path = Save.override_path + ".cfg"
	var save := Save.new()
	check(save.open(), "open")
	var attempt := save.begin("first_swing")
	check(not save.can_offer(attempt), "unfinished")
	save.settle(attempt, "first_swing", 3)
	var base := save.coins()
	check(base > 0, "ordinary reward")
	var offline := Ads.new(save)
	offline.set_consent(true)
	offline.preload_offer("result")
	check(not offline.is_available("result"), "offline")
	var fake := FakeAdProvider.new()
	var ads := Ads.new(save, fake)
	ads.preload_offer("result")
	check(not ads.is_available("result"), "consent")
	ads.set_consent(true)
	ads.preload_offer("result")
	check(not ads.request_rewarded("garage", attempt), "placement")
	check(ads.request_rewarded("result", attempt), "explicit request")
	check(not ads.request_rewarded("result", attempt), "single flight")
	fake.dismissed.emit(fake.token)
	check(save.coins() == base, "close alone")
	check(not save.can_offer(attempt), "no second request")
	var reopened := Save.new()
	check(reopened.open() and reopened.coins() == base, "pending persists")
	var second := reopened.begin("first_swing")
	reopened.settle(second, "first_swing", 0)
	check(not reopened.can_offer(second), "failure")
	check(not reopened.credit_bonus(fake.token, 51), "wrong amount")
	check(not reopened.credit_bonus("other", 50), "wrong token")
	var resumed := FakeAdProvider.new()
	var restored := Ads.new(reopened, resumed)
	resumed.earned.emit(fake.token, 50)
	resumed.earned.emit(fake.token, 50)
	check(reopened.coins() == base + 50, "late exactly once")
	check(save.open() and save.coins() == base + 50, "atomic reload")
	check(save.purchase("winch", 0), "purchase after bonus")
	var prefs := Pref.new()
	prefs.orientation = 1
	prefs.save_settings()
	Save.guest = true
	var guest := Save.new()
	check(guest.open() and guest.coins() == 0 and guest.tier("winch") == 0, "guest isolation")
	guest.settle(guest.begin("first_swing"), "first_swing", 3)
	check(guest.coins() == base and not guest.credit_bonus(fake.token, 50), "guest wallet")
	var guest_prefs := Pref.new()
	guest_prefs.load_settings()
	check(guest_prefs.orientation == 1, "inherit orientation")
	guest_prefs.orientation = 2
	guest_prefs.save_settings()
	Save.guest = false
	prefs.load_settings()
	check(prefs.orientation == 1, "owner settings preserved")
	check(save.open() and save.tier("winch") == 1 and save.coins() == base + 50 - 250, "owner preserved")
	var third := save.begin("first_swing")
	save.settle(third, "first_swing", 3)
	var current := save.coins()
	ads.set_consent(true)
	ads.preload_offer("result")
	check(ads.request_rewarded("result", third), "later contract")
	fake.earned.emit(fake.token, 50)
	fake.dismissed.emit(fake.token)
	check(save.open() and save.coins() == current + 50, "earned before close")
	for suffix in ["", "-guest"]:
		Save.remove_files(Save.override_path + suffix)
		DirAccess.remove_absolute(Pref.override_path + suffix)
	print("TEST %s bonus_smoke checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(0 if failures == 0 else 1)
