extends RefCounted

# Edges point from an intact support to the pieces it can hold.
var _dependents: Dictionary[StringName, Array] = {}
var _anchors: Array[StringName] = []
var _detached: Dictionary[StringName, bool] = {}


func add_piece(id: StringName, anchored: bool, supports: Array[StringName]) -> void:
	if not _dependents.has(id):
		_dependents[id] = []
	if anchored:
		_anchors.append(id)
	for support in supports:
		if not _dependents.has(support):
			_dependents[support] = []
		_dependents[support].append(id)


func detach(id: StringName) -> void:
	_detached[id] = true


func unsupported() -> Array[StringName]:
	var reachable: Dictionary[StringName, bool] = {}
	var pending: Array[StringName] = []
	for anchor in _anchors:
		if not _detached.has(anchor):
			reachable[anchor] = true
			pending.append(anchor)
	var cursor := 0
	while cursor < pending.size():
		var support := pending[cursor]
		cursor += 1
		for dependent: StringName in _dependents[support]:
			if not _detached.has(dependent) and not reachable.has(dependent):
				reachable[dependent] = true
				pending.append(dependent)
	var unsupported_ids: Array[StringName] = []
	for piece_id in _dependents:
		if not reachable.has(piece_id) and not _detached.has(piece_id):
			unsupported_ids.append(piece_id)
	unsupported_ids.sort_custom(func(left: StringName, right: StringName) -> bool:
		return String(left) < String(right))
	return unsupported_ids
