extends RefCounted

const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const MIN_SETTLE := 2.0
const MAX_SETTLE := 5.0

enum State { READY, ACTIVE, RESOLVING, RESULTS, EXITING }
enum Outcome { NONE, CLEARED, ABORTED, UNSETTLED, LIMIT, SALVAGE_DAMAGED, LOST_DEBRIS }

var state := State.READY
var outcome := Outcome.NONE
var id := 0
var site := 0
var swings := 0
var progress := 0
var stars := 0
var paused := false
var precision := false
var efficiency_met := false
var extra_seconds := 0
var elapsed := 0.0
var _limit_settle := 0.0
var _settle_seconds := 0.0


func start(attempt_id: int, site_index: int) -> bool:
	if state != State.READY or attempt_id <= 0:
		return false
	id = attempt_id
	site = site_index
	state = State.ACTIVE
	return true


func record_swing() -> void:
	if state == State.ACTIVE and not paused:
		swings += 1


func update_progress(weight: int, total: int, recovered := false, clearance_ready := false) -> bool:
	if state != State.ACTIVE and state != State.RESOLVING:
		return false
	progress = Rules.percent(weight, total)
	var spec := Catalog.SPECS[site]
	if state == State.ACTIVE and Rules.objective_met(site, weight, total) \
			and (spec.category != Spec.Category.SALVAGE or recovered) \
			and (not spec.clearance_zone.has_area() or clearance_ready):
		state = State.RESOLVING
		return true
	return false


func tick(delta: float, pending: int, dynamic_bodies: int, hits: Array = [], facts := {}) -> bool:
	if paused:
		return false
	var spec := Catalog.SPECS[site]
	if state == State.ACTIVE:
		elapsed += delta
		if spec.time_limit > 0.0 and elapsed >= spec.time_limit + extra_seconds:
			return _finish(Outcome.LIMIT)
		if spec.swing_limit > 0 and swings >= spec.swing_limit:
			_limit_settle += delta
			if _limit_settle >= MAX_SETTLE and pending == 0 and dynamic_bodies == 0:
				return _finish(Outcome.LIMIT)
		return false
	if state != State.RESOLVING:
		return false
	_settle_seconds += delta
	if pending > 0:
		return _finish(Outcome.UNSETTLED) if _settle_seconds >= MAX_SETTLE else false
	if _settle_seconds >= MAX_SETTLE or (_settle_seconds >= MIN_SETTLE and dynamic_bodies == 0):
		facts["elapsed"] = elapsed
		efficiency_met = swings > 0 and swings <= spec.par
		precision = Rules.mastery_met(spec, swings, hits, facts)
		stars = Rules.stars(site, swings, precision)
		return _finish(Outcome.CLEARED)
	return false


func lose_debris() -> bool:
	return _finish(Outcome.LOST_DEBRIS) if state == State.ACTIVE else false


func fail_salvage() -> bool:
	return _finish(Outcome.SALVAGE_DAMAGED) if state == State.ACTIVE or state == State.RESOLVING else false


func abort() -> bool:
	if state != State.ACTIVE:
		return false
	return _finish(Outcome.ABORTED)


func _finish(result: Outcome) -> bool:
	state = State.RESULTS
	outcome = result
	paused = false
	return true
