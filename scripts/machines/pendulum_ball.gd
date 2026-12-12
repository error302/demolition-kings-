extends RigidBody3D

signal struck(target: Object, velocity: Vector3, normal: Vector3, point: Vector3)

@export var maximum_speed := 9.0
@export var correction_rate := 13.0
@export var swipe_acceleration := 26.0
var anchor: Vector3
var cable_length := 3.48
var backswing_force := Vector3.ZERO
var pending_velocity := Vector3.ZERO
var brake := false
var cable_error := 0.0
var contacts := 0
var _previous_anchor: Vector3
var _previous_length := 3.48
var _incoming := Vector3.ZERO
var _touching: Dictionary[int, bool] = {}


func _ready() -> void:
	_previous_anchor = anchor
	_previous_length = cable_length


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var center := state.transform.origin
	contacts = state.get_contact_count()
	var seen: Dictionary[int, bool] = {}
	var strongest: Dictionary[int, Dictionary] = {}
	for index in range(contacts):
		var id := state.get_contact_collider_id(index)
		seen[id] = true
		if _touching.has(id) or brake:
			continue
		var point := state.get_contact_collider_position(index)
		var normal := state.get_contact_local_normal(index).normalized()
		if normal.dot(center - point) < 0.0:
			normal = -normal
		var incoming := _incoming - state.get_contact_collider_velocity_at_position(index)
		var closing_speed := -incoming.dot(normal)
		if not strongest.has(id) or closing_speed > strongest[id].speed:
			strongest[id] = {"index": index, "incoming": incoming, "normal": normal,
				"point": point, "speed": closing_speed}
	# The first manifold point can be an edge graze while another point on the
	# same body carries the hit. Emit the strongest one once per contact episode.
	for contact in strongest.values():
		var collider := state.get_contact_collider_object(contact.index)
		struck.emit.call_deferred(collider, contact.incoming, contact.normal, contact.point)
	_touching = seen

	var step := state.step
	var offset := center - anchor
	var radial := offset.normalized()
	if radial.is_zero_approx():
		return
	state.integrate_forces()
	var anchor_motion := ((anchor - _previous_anchor) / step).limit_length(4.0)
	var reel_speed := clampf((cable_length - _previous_length) / step, -2.0, 2.0)
	var relative := state.linear_velocity - anchor_motion
	var tangent := relative.slide(radial)
	var applied := pending_velocity.limit_length(swipe_acceleration * step)
	pending_velocity -= applied
	tangent += (applied + backswing_force * step).slide(radial)
	if brake:
		tangent *= exp(-9.0 * step)
	tangent = tangent.limit_length(maximum_speed)
	cable_error = offset.length() - cable_length
	var centripetal := 0.5 * tangent.length_squared() * step / maxf(cable_length, 0.5)
	var inward := clampf(reel_speed - cable_error * correction_rate - centripetal, -4.0, 4.0)
	state.linear_velocity = anchor_motion + tangent + radial * inward
	_incoming = state.linear_velocity
	_previous_anchor = anchor
	_previous_length = cable_length
