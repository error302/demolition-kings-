extends RigidBody3D

signal landed(point: Vector3, strength: float, surface: StringName)

var surface := &"stone"
var _cooldown := 0.0


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_cooldown = maxf(0.0, _cooldown - state.step)
	if _cooldown > 0.0:
		return
	var strongest := 1.55
	var point := Vector3.ZERO
	for index in range(state.get_contact_count()):
		# Impulse per kilogram rejects resting contacts and uses the actual solver response.
		var strength := state.get_contact_impulse(index).length() * state.inverse_mass
		if strength > strongest:
			strongest = strength
			point = state.get_contact_collider_position(index)
	if point.is_finite() and strongest > 1.55:
		_cooldown = 0.24
		landed.emit.call_deferred(point, strongest, surface)
