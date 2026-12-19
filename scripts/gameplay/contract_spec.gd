extends Resource

enum Category { STANDARD, PRECISION, LIMITED_SWINGS, TIMED, CHAIN, SALVAGE, CLEARANCE }
enum Mastery { DIRECT_PATTERN, CHAIN, PRESERVE, TIME, SALVAGE }

const CATEGORIES := ["Standard demolition", "Precision", "Limited swings", "Timed job",
	"Chain reaction", "Salvage", "Site clearance"]

@export var id := ""
@export var title := ""
@export_enum("Residential", "Commercial", "Industrial") var district := "Residential"
@export var category: Category
@export_file("*.tscn") var scene_path := ""
# Optional dozer route. Bounds use world X/Z, as do clearance markings.
@export var collection_bay := Rect2()
@export var push_targets: Array[StringName] = []
@export_range(-60, 60) var dozer_heading_degrees := 0.0
@export var dozer_hint := ""
@export var allows_excavator := false
@export var machine := "Crawler crane"
@export var primary := ""
@export var efficiency := ""
@export var mastery_label := ""
@export var tutorial := ""
@export var hud_hint := ""
@export var target_percent := 100
@export_range(1, 100) var mark_percent := 100
@export var par := 2
@export var mastery_par := 1
@export var swing_limit := 0
@export var time_limit := 0.0
@export var mastery: Mastery
@export var required_hits: Array[StringName] = []
@export var any_required_hit := false
@export var chain_goal := 0
@export var require_preservation := false
@export var mastery_seconds := 0.0
@export var pieces: Array[Dictionary] = []
# Optional order lock: {"id": "ChargingHanger", "requires": "ForgeFoot"} keeps
# the first module intact until the second module has been released.
@export var braced: Array[Dictionary] = []
@export var protected_objects: Array[Dictionary] = []
@export var restricted := Rect2()
@export var salvage_piece: StringName
@export var recovery_zone := Rect2()
@export var clearance_zone := Rect2()
# Loose rubble chunks ({id, position, size, tint, mass}) placed outside any
# clearance zone. A careless swing can knock them into the zone; while one
# rests there the clearance stays blocked.
@export var loose_rubble: Array[Dictionary] = []
# TNT charges the player may place on this site. 0 means the site has none.
@export_range(0, 3) var tnt_charges := 0
# Blast radius in metres and impulse power for one charge.
@export var tnt_radius := 2.4
@export var tnt_power := 7.5
@export var scenery: PackedScene
@export var ground := Color("#555e62")
@export var camera_focus := Vector3(0, 1.65, 0.7)
@export var camera_offset := Vector3.ZERO


func dozer_objectives() -> Array[String]:
	var safety := "Avoid the protected controls" if not restricted.has_area() else "Spare the cabinet and avoid the striped zone"
	return ["Park all %d pieces in the green bay and clear the lane." % pieces.size(),
		"Use at most %d forward passes." % par,
		"%s in %d %s." % [safety, mastery_par, "pass" if mastery_par == 1 else "passes"]]


func category_name() -> String:
	return CATEGORIES[category]
