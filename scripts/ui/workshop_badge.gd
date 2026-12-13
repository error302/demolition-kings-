extends Control

const INK := Color("#102e50")
const GOLD := Color("#ffc72a")
const STEEL := Color("#eaf7ff")
const TINT := {"winch":"#1987bc", "return":"#e56328", "lift":"#5877d6", "overtime":"#9449ce", "coast":"#05a39c"}
var item: String


func _init(id: String) -> void:
	item = id
	custom_minimum_size = Vector2(114, 126)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform(size * 0.5)
	draw_circle(Vector2(0,6), 54, INK, true, -1, true)
	draw_circle(Vector2.ZERO, 53, Color(TINT[item]), true, -1, true)
	draw_arc(Vector2.ZERO, 49, 3.5, 5.7, 24, Color(1,1,1,0.5), 3, true)
	match item:
		"winch":
			draw_line(Vector2(0,-10), Vector2(0,11), STEEL, 7, true)
			draw_arc(Vector2(11,13), 11, 0, PI, 20, GOLD, 8, true)
			for i in range(-3,4):
				var x := i*8
				draw_line(Vector2(x,-31), Vector2(x,-4), GOLD if abs(i)==3 else STEEL, 6, true)
		"return":
			draw_colored_polygon(PackedVector2Array([Vector2(-21,-8), Vector2(5,-8), Vector2(15,15), Vector2(34,21), Vector2(-9,24), Vector2(-23,13)]), GOLD)
			draw_arc(Vector2(0,2), 27, PI, 5.9, 28, STEEL, 5, true)
			draw_polyline(PackedVector2Array([Vector2(13,-12), Vector2(27,-6), Vector2(31,-20)]), STEEL, 5, true)
		"lift":
			for x in [-15,15]:
				draw_line(Vector2(x,15), Vector2(x,-12), STEEL, 7,true)
				draw_line(Vector2(x,19), Vector2(x,3), INK, 12,true)
			draw_line(Vector2(-32,21), Vector2(32,21), GOLD,10,true)
			draw_polyline(PackedVector2Array([Vector2(-18,-15), Vector2(0,-29), Vector2(18,-15)]), GOLD,7,true)
		"overtime":
			draw_line(Vector2(-10,-33),Vector2(10,-33),GOLD,7,true)
			draw_circle(Vector2(0,3), 28, STEEL, false, 6,true)
			draw_polyline(PackedVector2Array([Vector2(0,-15),Vector2(0,4),Vector2(14,9)]), GOLD,6,true)
		"coast":
			draw_circle(Vector2(8,-11), 15, GOLD,true,-1,true)
			for i in 2:
				var wave := PackedVector2Array()
				for x in range(-31,32):
					wave.append(Vector2(x,9 + 13*i + 4*sin(x*.14)))
				draw_polyline(wave, STEEL,5,true)
