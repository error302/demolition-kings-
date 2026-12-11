extends RefCounted

const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const SPECS: Array[Spec] = [
	preload("res://assets/contracts/first_swing.tres"),
	preload("res://assets/contracts/loading_bay.tres"),
	preload("res://assets/contracts/stack_yard.tres"),
	preload("res://assets/contracts/cedar_house.tres"),
	preload("res://assets/contracts/service_lane.tres"),
	preload("res://assets/contracts/old_garden_wall.tres"),
	preload("res://assets/contracts/salvage_bay.tres"),
]
const ORDER: Array[int] = [0, 3, 1, 2, 4, 5, 6]


static func next(site: int) -> int:
	return ORDER[(ORDER.find(site) + 1) % ORDER.size()]


static func has_id(id: Variant) -> bool:
	return SPECS.any(func(spec: Spec) -> bool: return spec.id == id)
