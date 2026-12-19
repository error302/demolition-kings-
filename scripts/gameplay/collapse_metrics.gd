extends RefCounted

const WINDOW_USEC := 6_000_000
const MAX_SAMPLES := 2048

var _started := 0
var _previous := 0
var _samples := PackedFloat32Array()
var _physics_peak := 0.0
var _pairs_peak := 0


var _low := false
var _draw_peak := 0


func start(low := false) -> void:
	if _started != 0:
		return
	_low = low
	_draw_peak = 0
	_started = Time.get_ticks_usec()
	_samples.clear()
	_physics_peak = 0.0
	_pairs_peak = 0


func discard() -> void:
	_started = 0


func sample(site_name: String, wall) -> void:
	var now := Time.get_ticks_usec()
	if _started == 0:
		_previous = now
		return
	if _previous > 0 and _samples.size() < MAX_SAMPLES:
		_samples.append(float(now - _previous) / 1000.0)
	_previous = now
	if DisplayServer.get_name() != "headless":
		var calls := wall.get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) as int
		_draw_peak = maxi(_draw_peak, calls)
	_physics_peak = maxf(_physics_peak, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_pairs_peak = maxi(_pairs_peak, int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)))
	if now - _started < WINDOW_USEC:
		return
	finish(site_name, wall)


func finish(site_name: String, wall) -> void:
	if _started == 0 or _samples.is_empty():
		discard()
		return
	var now := Time.get_ticks_usec()
	_samples.sort()
	var result := {
		"graphics": "low" if _low else "medium", "fps_cap": Engine.max_fps, "draw_peak": _draw_peak,
		"site": site_name, "sample_count": _samples.size(), "window_ms": (now - _started) / 1000.0,
		"p50_ms": _percentile(0.50), "p95_ms": _percentile(0.95),
		"p99_ms": _percentile(0.99), "max_ms": snappedf(_samples[-1], 0.01),
		"physics_peak_ms": snappedf(_physics_peak, 0.01), "collision_pairs_peak": _pairs_peak,
		"detached": wall.detached_count, "pieces": wall.piece_count(),
		"detached_weight": wall.detached_weight, "total_weight": wall.total_weight,
		"direct_hits": wall.direct_hits,
		"peak_active": wall.debris.peak, "active_end": wall.debris.active_count(),
		"peak_queued": wall.peak_pending, "pending_end": wall.pending_count(),
		"releases_per_tick": wall.peak_releases, "cap_wait_ticks": wall.cap_wait_ticks,
		"graph_peak_usec": wall.peak_graph_usec,
		"retired": wall.debris.retired, "escaped": wall.debris.escaped,
	}
	print("M2_METRICS ", JSON.stringify(result))
	discard()


func _percentile(fraction: float) -> float:
	return snappedf(_samples[ceili(_samples.size() * fraction) - 1], 0.01)
