extends RefCounted

# Painted edges are fixed, only the interior stretches. Cache shared states.
const GOLD := preload("res://assets/ui/foundry/gold.svg")
const STEEL := preload("res://assets/ui/foundry/steel.svg")
const GRAPHITE := preload("res://assets/ui/foundry/graphite.svg")
static var _frames := {}


static func frame(texture: Texture2D, tint := Color.WHITE) -> StyleBoxTexture:
	var key := str(texture.get_instance_id()) + tint.to_html()
	if _frames.has(key):
		return _frames[key]
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.modulate_color = tint
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		box.set_texture_margin(side, 43 if side in [SIDE_LEFT, SIDE_RIGHT] else 36)
		box.set_content_margin(side, 16 if side == SIDE_BOTTOM else 9)
	_frames[key] = box
	return box


static func style(button: Button, primary := false, accent := false) -> void:
	var surface := GOLD if primary else (STEEL if accent else GRAPHITE)
	button.add_theme_stylebox_override("normal", frame(surface))
	button.add_theme_stylebox_override("hover", frame(GOLD if primary else STEEL))
	button.add_theme_stylebox_override("pressed", frame(surface, Color("#dcdded")))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("#132138") if primary else Color("#fff7e5"))


static func icon(title: String) -> Texture2D:
	return load("res://assets/ui/foundry/%s.svg" % title.get_slice(" ", 0).to_lower())
