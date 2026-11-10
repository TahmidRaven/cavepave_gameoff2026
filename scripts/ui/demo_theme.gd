extends RefCounted

const FONT = preload("res://assets/fonts/m5x7.ttf")

const INK := Color("17140f")
const PAPER := Color("a1b2ea")
const MUTED := Color("baad94")
const GOLD := Color("f2b35f")
const FRIEND := Color("7dccbc")
const DANGER := Color("e68d79")

static func panel(fill: Color, border := Color("64533e")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

static func label(text: String, font_size := 18, color := PAPER) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font", FONT)
	# Keep the existing text hierarchy on m5x7's native 16-pixel size grid.
	result.add_theme_font_size_override("font_size", 48 if font_size >= 28 else 32)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func button(text: String) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(120, 44)
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_override("font", FONT)
	result.add_theme_font_size_override("font_size", 32)
	result.add_theme_color_override("font_color", PAPER)
	result.add_theme_stylebox_override("normal", panel(Color("30291f")))
	result.add_theme_stylebox_override("hover", panel(Color("493b28"), GOLD))
	result.add_theme_stylebox_override("pressed", panel(Color("635034"), GOLD))
	result.add_theme_stylebox_override("disabled", panel(Color("211e19"), Color("3e382f")))
	return result
