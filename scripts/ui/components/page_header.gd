extends PanelContainer

# Screen header plate modelled on the reference mockups: a charcoal plate
# with a gold border, a centred Display-variation title, and a back button
# slot on the left. Connect back_button.pressed in the owning screen; hide
# back_button (and/or call set_title("")) when a screen has no back action.
# A same-width spacer keeps the title centred whether or not the button shows.

var back_button: Button

var _title_label: Label
var _title_text := ""


func _init(title_text: String = "") -> void:
	_title_text = title_text
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#202B38")
	plate.border_color = Color("#FFD43B")
	plate.set_border_width_all(3)
	plate.set_corner_radius_all(16)
	plate.set_content_margin_all(10)
	plate.shadow_color = Color(0, 0, 0, 0.35)
	plate.shadow_size = 4
	plate.shadow_offset = Vector2(0, 3)
	add_theme_stylebox_override("panel", plate)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	back_button = Button.new()
	back_button.text = "<"
	back_button.tooltip_text = "Back"
	back_button.custom_minimum_size = Vector2(64, 64)
	back_button.add_theme_font_size_override("font_size", 36)

	_title_label = Label.new()
	_title_label.text = _title_text
	_title_label.theme_type_variation = &"Display"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(64, 64)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	row.add_child(back_button)
	row.add_child(_title_label)
	row.add_child(spacer)
	add_child(row)


func set_title(text: String) -> void:
	_title_text = text
	if _title_label != null:
		_title_label.text = text


func get_title() -> String:
	return _title_text
