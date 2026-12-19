extends SceneTree

# Verifies the pure impact-tier computation behind ImpactEffects.play():
# light/medium/heavy boundaries must stay stable so feel changes cannot
# silently drift physics-adjacent behaviour.

const ImpactEffects := preload("res://scripts/gameplay/impact_effects.gd")
const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Strength is intensity/12 clamped. Boundaries: fragments 0.14,
	# haptic 0.25, shake 0.55, break audio 0.72.
	var light := ImpactEffects.tier_for(1.2, true)
	_check(not light.fragments and light.haptic_ms == 0 and not light.shake and not light.break_audio,
		"Light direct hit: dust only")

	var medium := ImpactEffects.tier_for(3.0, true)
	_check(medium.fragments and medium.haptic_ms > 0 and not medium.shake and not medium.break_audio,
		"Medium direct hit: fragments + haptic, no shake")

	var heavy := ImpactEffects.tier_for(7.2, true)
	_check(heavy.fragments and heavy.haptic_ms > 0 and heavy.shake and not heavy.break_audio,
		"Heavy direct hit: shake at 0.60 strength")

	var strongest := ImpactEffects.tier_for(11.0, true)
	_check(strongest.shake and strongest.break_audio and strongest.haptic_ms >= heavy.haptic_ms,
		"Strongest direct hit: break audio and full haptic")

	var indirect := ImpactEffects.tier_for(11.0, false)
	_check(not indirect.fragments and indirect.haptic_ms == 0 and not indirect.shake and not indirect.break_audio,
		"Indirect landing: no fragments, haptics, shake or break audio at any strength")

	_check(is_zero_approx(float(ImpactEffects.tier_for(0.0, true).strength)), "Zero intensity is zero strength")
	_check(float(ImpactEffects.tier_for(99.0, true).strength) == 1.0, "Strength clamps to 1")

	# Boundary probes just inside/outside each threshold (0.14/0.55/0.72 are
	# not exact in binary floating point, so probe either side).
	_check(not ImpactEffects.tier_for(1.67, true).fragments, "Below fragment threshold (intensity 1.67)")
	_check(ImpactEffects.tier_for(1.69, true).fragments, "Above fragment threshold (intensity 1.69)")
	_check(ImpactEffects.tier_for(2.99, true).haptic_ms == 0, "Below haptic threshold (intensity 2.99)")
	_check(ImpactEffects.tier_for(3.0, true).haptic_ms > 0, "At haptic threshold (intensity 3.0)")
	_check(not ImpactEffects.tier_for(6.59, true).shake, "Below shake threshold (intensity 6.59)")
	_check(ImpactEffects.tier_for(6.61, true).shake, "Above shake threshold (intensity 6.61)")
	_check(not ImpactEffects.tier_for(8.63, true).break_audio, "Below break threshold (intensity 8.63)")
	_check(ImpactEffects.tier_for(8.66, true).break_audio, "Above break threshold (intensity 8.66)")

	for group: String in SoundLibrary.GROUPS:
		var all_present := true
		for file: String in SoundLibrary.GROUPS[group]:
			if not ResourceLoader.exists("res://assets/audio/" + file):
				all_present = false
		_check(all_present, "sound group files exist: " + group)
	_check(SoundLibrary.bus_for("blade_scrape") == &"Machinery", "blade scrape routes to Machinery")
	_check(SoundLibrary.bus_for("slew") == &"Machinery", "slew routes to Machinery")
	_check(SoundLibrary.bus_for("reverse_beep") == &"Machinery", "reverse beep routes to Machinery")
	_check(SoundLibrary.bus_for("engine_start") == &"Machinery", "engine cues route to Machinery")
	_check(SoundLibrary.bus_for("achievement_major") == &"Achievement", "achievement stings route to Achievement")
	_check(SoundLibrary.bus_for("ui_back") == &"Interface", "ui_back routes to Interface")

	print("TEST %s juice_tiers_smoke checks=%d failures=%d" % ["PASS" if not failures else "FAIL", checks, failures])
	quit(1 if failures else 0)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
