class_name Hud
extends CanvasLayer
## On-screen display, kept quiet and mostly pictures:
## treasure and hint bulbs top-left, the baby you're looking for top-centre (a shadow until
## found, then in colour, then with a heart once safe) with progress dots, and a pause icon.
## Touch buttons only appear once the screen has been touched.

signal pause_pressed

var _gem_icon: TextureRect
var _gem_n: Label
var _bulbs: HBoxContainer
var _goal: Control
var _goal_bg: Panel
var _baby: TextureRect
var _goal_mark: TextureRect
var _dots: HBoxContainer
var _arrow: Polygon2D
var _arrow_icon: Sprite2D
var _arrow_t := 0.0
var _arrow_dir := 1
var _title: Label
var _touch: Array = []
var _pause_btn: TextureButton
var _touch_on := false
var _an := ""
var _state := ""
var _gem_pulse := 0.0
var _bulb_pulse := 0.0
var _last_gems := -1
var _last_hints := -1
var _toast: Label
var _toast_t := 0.0

func _ready() -> void:
	layer = 10
	_gem_icon = TextureRect.new(); _gem_icon.texture = Icons.tex("gem"); _gem_icon.position = Vector2(6, 6); add_child(_gem_icon)
	_gem_n = UI.outlined(UI.label("0", 10, Color.WHITE, 0)); _gem_n.position = Vector2(17, 1); add_child(_gem_n)
	_bulbs = HBoxContainer.new(); _bulbs.add_theme_constant_override("separation", 2); _bulbs.position = Vector2(6, 17); add_child(_bulbs)
	_goal = Control.new(); add_child(_goal)
	_goal_bg = Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.08, 0.1, 0.15, 0.88); sb.border_color = Color(1, 1, 1, 0.25); sb.set_border_width_all(1); sb.set_corner_radius_all(4)
	_goal_bg.add_theme_stylebox_override("panel", sb); _goal.add_child(_goal_bg)
	_baby = TextureRect.new(); _baby.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; _goal.add_child(_baby)
	_goal_mark = TextureRect.new(); _goal.add_child(_goal_mark)
	_dots = HBoxContainer.new(); _dots.add_theme_constant_override("separation", 2); _goal.add_child(_dots)
	_arrow = Polygon2D.new(); _arrow.polygon = PackedVector2Array([Vector2(0, -8), Vector2(12, 0), Vector2(0, 8)]); _arrow.color = Color("#ffe27a"); _arrow.visible = false; add_child(_arrow)
	var ol := Line2D.new(); ol.points = PackedVector2Array([Vector2(0, -8), Vector2(12, 0), Vector2(0, 8), Vector2(0, -8)]); ol.width = 1.0; ol.default_color = Color(0, 0, 0, 0.8); _arrow.add_child(ol)
	_arrow_icon = Sprite2D.new(); _arrow_icon.visible = false; add_child(_arrow_icon)
	_title = UI.outlined(UI.label("", 14, Color.WHITE, 1), Color(0, 0, 0, 0.8), 4); _title.modulate.a = 0.0; add_child(_title)
	_toast = UI.outlined(UI.label("", 9, Color.WHITE, 1)); _toast.visible = false; add_child(_toast)
	_pause_btn = TextureButton.new(); _pause_btn.texture_normal = Icons.tex("pause"); _pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.ignore_texture_size = true; _pause_btn.stretch_mode = TextureButton.STRETCH_KEEP_CENTERED; _pause_btn.custom_minimum_size = Vector2(18, 18); _pause_btn.size = Vector2(18, 18)
	_pause_btn.pressed.connect(func(): pause_pressed.emit()); _pause_btn.modulate.a = 0.8; add_child(_pause_btn)
	_touch_on = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	_make_touch()
	get_viewport().size_changed.connect(_layout)
	_layout()

## Called once per level: which baby, where we are in the chapter.
func setup(an: String, idx: int, total: int, done: Array) -> void:
	_an = an
	for ch in _dots.get_children(): ch.queue_free()
	for i in total:
		var d := TextureRect.new()
		d.texture = Icons.tex("dot_on" if i == idx else ("dot_done" if done[i] else "dot")); d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dots.add_child(d)
	set_state("")

func set_state(s: String) -> void:
	if s == _state and _baby.texture != null: return
	_state = s
	_baby.texture = Icons.baby_shadow(_an) if s == "lost" or s == "" else Icons.baby(_an)
	_goal_mark.texture = Icons.tex("heart") if s == "safe" else null
	if s == "carried": _goal_mark.texture = Icons.tex("tent")
	_layout()

func set_counts(gems: int, hints: int) -> void:
	if gems != _last_gems:
		if _last_gems >= 0 and gems > _last_gems: _gem_pulse = 0.25
		_last_gems = gems; _gem_n.text = str(gems)
	if hints != _last_hints:
		if _last_hints >= 0 and hints > _last_hints: _bulb_pulse = 0.5
		_last_hints = hints
		for ch in _bulbs.get_children(): ch.queue_free()
		for i in maxi(hints, 1):
			var b := TextureRect.new(); b.texture = Icons.tex("bulb" if hints > 0 else "bulb_off"); _bulbs.add_child(b)
		if hints > 5:
			for i in range(5, hints): _bulbs.get_child(i).visible = false

## No hints left: the empty bulb gives a little shake.
func bulb_nope() -> void:
	var tw := create_tween()
	for k in 4: tw.tween_property(_bulbs, "position:x", 6.0 + (2.0 if k % 2 == 0 else -2.0), 0.05)
	tw.tween_property(_bulbs, "position:x", 6.0, 0.05)

## The place name, shown softly for a moment when a landscape starts.
func title(text: String) -> void:
	_title.text = text; _layout()
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.6); tw.tween_interval(1.8); tw.tween_property(_title, "modulate:a", 0.0, 0.9)

## Only for rare cases where words are truly needed.
func toast(text: String, secs: float = 3.0) -> void:
	_toast.text = text; _toast.visible = true; _toast_t = secs; _layout()

## A gentle arrow at the screen edge pointing the way, with a small picture of what it points to.
func show_arrow(dir: int, secs: float = 4.0, icon: Texture2D = null) -> void:
	_arrow_dir = dir; _arrow_t = secs
	_arrow_icon.texture = icon; _arrow_icon.visible = icon != null

func _circle_tex(sz: int, glyph: String) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := sz / 2.0
	for y in sz:
		for x in sz:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length()
			if d < c - 1: img.set_pixel(x, y, Color(1, 1, 1, 0.28 if d < c - 3 else 0.6))
	var col := Color(0.1, 0.1, 0.1, 0.85)
	var m := int(c)
	match glyph:
		"left": for k in 9: for j in range(-k, k + 1): img.set_pixel(m - 6 + k, m + j, col)
		"right": for k in 9: for j in range(-k, k + 1): img.set_pixel(m + 6 - k, m + j, col)
		"up": for k in 9: for j in range(-k, k + 1): img.set_pixel(m + j, m - 6 + k, col)
		"search":
			for a in 24:
				var an := a * TAU / 24.0
				img.set_pixel(m - 2 + int(round(cos(an) * 6)), m - 2 + int(round(sin(an) * 6)), col)
				img.set_pixel(m - 2 + int(round(cos(an) * 5)), m - 2 + int(round(sin(an) * 5)), col)
			for k in 6: img.set_pixel(m + 3 + k, m + 3 + k, col); img.set_pixel(m + 4 + k, m + 3 + k, col)
		"hint":
			for y in range(-6, 3): for x in range(-4, 5):
				if Vector2(x, y + 1).length() < 5.2: img.set_pixel(m + x, m + y, Color("#ffd23f"))
			for y in range(4, 8): for x in range(-2, 3): img.set_pixel(m + x, m + y, col)
	return ImageTexture.create_from_image(img)

func _make_touch() -> void:
	for spec in [["left", "left", 34], ["right", "right", 34], ["jump", "up", 38], ["search", "search", 34], ["hint", "hint", 24]]:
		var b := TouchScreenButton.new()
		b.texture_normal = _circle_tex(spec[2], spec[1]); b.action = spec[0]; b.passby_press = spec[0] == "left" or spec[0] == "right"
		var s := RectangleShape2D.new(); s.size = Vector2(spec[2], spec[2]) * 1.15; b.shape = s; b.shape_centered = false
		b.set_meta("sz", spec[2]); b.set_meta("name", spec[0])
		b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
		b.visible = false
		add_child(b); _touch.append(b)

func _input(e: InputEvent) -> void:
	# touch buttons appear when the screen is touched and hide again for keyboard or controller
	if e is InputEventScreenTouch and not _touch_on: _touch_on = true; _layout()
	elif (e is InputEventKey or e is InputEventJoypadButton) and _touch_on: _touch_on = false; _layout()

func touch_active() -> bool: return _touch_on

func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	_pause_btn.position = Vector2(vs.x - 22, 4)
	var bw := 66.0
	_goal.position = Vector2(roundf((vs.x - bw) / 2.0), 3)
	_goal_bg.size = Vector2(bw, 30)
	if _baby.texture:
		var ts := _baby.texture.get_size()
		_baby.size = ts; _baby.position = Vector2(roundf((bw - ts.x) / 2.0), roundf(3 + (18 - ts.y) / 2.0))
	if _goal_mark.texture: _goal_mark.size = _goal_mark.texture.get_size(); _goal_mark.position = Vector2(bw - _goal_mark.size.x - 2, 2)
	_dots.position = Vector2(roundf((bw - (_dots.get_child_count() * 6 - 2)) / 2.0), 23)
	_title.size = Vector2(vs.x, 20); _title.position = Vector2(0, vs.y * 0.28)
	_toast.size = Vector2(vs.x, 14); _toast.position = Vector2(0, vs.y * 0.24)
	for b in _touch:
		b.visible = _touch_on
		match b.get_meta("name"):
			"left": b.position = Vector2(8, vs.y - 44)
			"right": b.position = Vector2(48, vs.y - 44)
			"jump": b.position = Vector2(vs.x - 46, vs.y - 50)
			"search": b.position = Vector2(vs.x - 88, vs.y - 42)
			"hint": b.position = Vector2(vs.x - 34, vs.y - 82)

func _process(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	_gem_pulse = maxf(0.0, _gem_pulse - dt); _bulb_pulse = maxf(0.0, _bulb_pulse - dt)
	var gs := 1.0 + _gem_pulse * 1.6
	_gem_icon.scale = Vector2(gs, gs); _gem_icon.pivot_offset = Vector2(4, 3.5)
	_bulbs.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.5, 0.8), _bulb_pulse * 2.0)
	if _toast_t > 0.0:
		_toast_t -= dt
		if _toast_t <= 0.0: _toast.visible = false
	_arrow.visible = _arrow_t > 0.0
	_arrow_icon.visible = _arrow_t > 0.0 and _arrow_icon.texture != null
	if _arrow_t > 0.0:
		_arrow_t -= dt
		var a := clampf(_arrow_t / 0.5, 0.0, 1.0)
		_arrow.scale = Vector2(_arrow_dir, 1)
		_arrow.position = Vector2(roundf(vs.x * 0.5 + _arrow_dir * (vs.x * 0.5 - 22.0) + sin(Time.get_ticks_msec() / 160.0) * 3.0 * _arrow_dir), roundf(vs.y * 0.45))
		_arrow.modulate.a = a
		_arrow_icon.position = _arrow.position + Vector2(-_arrow_dir * 10.0, -16.0); _arrow_icon.modulate.a = a
