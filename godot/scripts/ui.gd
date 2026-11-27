class_name UI
extends RefCounted
## A small pixel-style look for every panel and button in the game.

static var _theme: Theme

static func box(bg: Color, border: Color = Color.BLACK, bw: int = 2, pad: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw); s.set_content_margin_all(pad)
	s.set_corner_radius_all(0)
	return s

static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new()
	t.set_default_font_size(11)
	t.set_stylebox("normal", "Button", box(Color("#e9e2cf")))
	t.set_stylebox("hover", "Button", box(Color("#fff3c4")))
	t.set_stylebox("pressed", "Button", box(Color("#ffd23f")))
	t.set_stylebox("disabled", "Button", box(Color("#bdb8a8")))
	t.set_stylebox("focus", "Button", box(Color(1, 0.82, 0.25, 0.0), Color("#ffd23f"), 3, 6))
	t.set_color("font_color", "Button", Color("#1a1a1a")); t.set_color("font_hover_color", "Button", Color("#1a1a1a"))
	t.set_color("font_pressed_color", "Button", Color("#1a1a1a")); t.set_color("font_focus_color", "Button", Color("#1a1a1a"))
	t.set_color("font_disabled_color", "Button", Color("#6a6a62"))
	t.set_stylebox("panel", "PanelContainer", box(Color("#d8d1bc"), Color.BLACK, 3, 10))
	t.set_color("font_color", "Label", Color("#1a1a1a"))
	_theme = t
	return t

static func button(text: String, w: float = 0, h: float = 24) -> Button:
	var b := Button.new()
	b.text = text; b.custom_minimum_size = Vector2(w, h); b.focus_mode = Control.FOCUS_ALL
	b.theme = theme()
	return b

static func label(text: String, size: int = 11, col: Color = Color("#1a1a1a"), align: int = 1) -> Label:
	var l := Label.new()
	l.text = text; l.horizontal_alignment = align as HorizontalAlignment
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func outlined(l: Label, col: Color = Color.BLACK, sz: int = 3) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_color_override("font_outline_color", col); l.add_theme_constant_override("outline_size", sz)
	return l

static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme()
	return p
