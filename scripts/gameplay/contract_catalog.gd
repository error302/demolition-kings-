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
	preload("res://assets/contracts/timber_shed.tres"),
	preload("res://assets/contracts/keep_the_gate.tres"),
	preload("res://assets/contracts/brick_duplex.tres"),
	preload("res://assets/contracts/corner_row.tres"),
	preload("res://assets/contracts/small_storefront.tres"),
	preload("res://assets/contracts/courtyard_house.tres"),
	preload("res://assets/contracts/warehouse_row.tres"),
	preload("res://assets/contracts/clear_the_drive.tres"),
	preload("res://assets/contracts/loading_dock.tres"),
	preload("res://assets/contracts/concrete_office.tres"),
	preload("res://assets/contracts/three_swings.tres"),
	preload("res://assets/contracts/glass_annex.tres"),
	preload("res://assets/contracts/narrow_service_lane.tres"),
	preload("res://assets/contracts/split_level_store.tres"),
	preload("res://assets/contracts/deadline_depot.tres"),
	preload("res://assets/contracts/factory_gatehouse.tres"),
	preload("res://assets/contracts/sorting_yard.tres"),
	preload("res://assets/contracts/machinery_annex.tres"),
	preload("res://assets/contracts/twin_towers.tres"),
	preload("res://assets/contracts/workshop_strip.tres"),
	preload("res://assets/contracts/clear_access.tres"),
	# Jobs 29 and 30 close the campaign; ORDER keeps the authored play sequence.
	preload("res://assets/contracts/final_shift.tres"),
	preload("res://assets/contracts/kings_contract.tres"),
]
const ORDER: Array[int] = [0, 3, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29]


static func next(site: int) -> int:
	return ORDER[(ORDER.find(site) + 1) % ORDER.size()]


static func has_id(id: Variant) -> bool:
	return SPECS.any(func(spec: Spec) -> bool: return spec.id == id)
