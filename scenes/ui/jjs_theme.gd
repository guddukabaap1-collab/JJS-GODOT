class_name JJSTheme
extends RefCounted

static func style_button(btn: Button, bg: Color, border: Color, text_col: Color = Color(0.95, 0.97, 1.0)) -> void:
	if not btn:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	btn.add_theme_stylebox_override("normal", sb)

	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.16)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = border.darkened(0.25)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", text_col)

static func style_bar(bar: ProgressBar, fill: Color, bg: Color = Color(0.08, 0.10, 0.16, 0.85)) -> void:
	if not bar:
		return
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = bg
	bg_sb.set_corner_radius_all(6)
	bg_sb.border_color = Color(0.28, 0.34, 0.48, 0.8)
	bg_sb.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", bg_sb)

	var fg_sb := StyleBoxFlat.new()
	fg_sb.bg_color = fill
	fg_sb.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fg_sb)
