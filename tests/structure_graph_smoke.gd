extends SceneTree

const StructureGraph := preload("res://scripts/destruction/structure_graph.gd")

var _failures := 0
var _checks := 0


func _initialize() -> void:
	var graph := StructureGraph.new()
	graph.add_piece(&"left", true, [])
	graph.add_piece(&"right", true, [])
	graph.add_piece(&"deck", false, [&"left", &"right"])
	graph.add_piece(&"cab", false, [&"deck"])
	graph.add_piece(&"cycle_b", false, [&"cycle_a"])
	graph.add_piece(&"cycle_a", false, [&"cycle_b"])
	_check(graph.unsupported() == [&"cycle_a", &"cycle_b"], "Unanchored cycle is unsupported")
	graph.detach(&"left")
	_check(graph.unsupported() == [&"cycle_a", &"cycle_b"], "Alternate anchor keeps bridge and cab intact")
	graph.detach(&"right")
	_check(graph.unsupported() == [&"cab", &"cycle_a", &"cycle_b", &"deck"], "Loss of last anchor exposes entire dependent chain in stable order")
	graph.detach(&"deck")
	graph.detach(&"deck")
	_check(graph.unsupported() == [&"cab", &"cycle_a", &"cycle_b"], "Duplicate detach leaves the same graph state")
	if _failures == 0:
		print("TEST PASS structure_graph_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL structure_graph_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", description)
	else:
		_failures += 1
		push_error(description)
