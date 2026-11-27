class_name SUI
extends CanvasLayer
## Everything on screen for the Sanctuary: a row of tool pictures, a few icon buttons, a strip of
## pictures showing what the nearest home still needs, and the bag, goals, map and pause cards.
## Words are kept to names and the odd short hint.

var s: Sanct
var _slots: Array = []
var _counts: Array = []
var _wood: Label
var _wood_ic: TextureRect
var _strip: PanelContainer
var _strip_row: HBoxContainer
var _strip_sig := ""
var _zone: Label
var _zone_tw: Tween
var _touch: Array = []
var _touch_on := false
var _m: CanvasLayer = null
var _top_right: Array = []
var _bag_tab := 0
var _bag_box: GridContainer
var _bag_foot: Label
var _bag_cost: HBoxContainer

func _ready() -> void:
	layer = 10
	var bar := HBoxContainer.new(); bar.position = Vector2(4, 4); bar.add_theme_constant_override("separation", 1); add_child(bar)
	var names := ["hand", "axe", "shovel", "bucket", "fence", "bag"]
	for i in 6:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(22, 22)
		b.icon = SArt.icon(names[i]); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.expand_icon = false
		b.pressed.connect(func(): s.set_tool(i))
		bar.add_child(b); _slots.append(b)
		var l := UI.outlined(UI.label("", 8, Color.WHITE, 2), Color.BLACK, 3)
		l.position = Vector2(0, 11); l.size = Vector2(21, 10); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l); _counts.append(l)
	_wood_ic = TextureRect.new(); _wood_ic.texture = SArt.icon("wood"); _wood_ic.position = Vector2(5, 28); add_child(_wood_ic)
	_wood = UI.outlined(UI.label("0", 8, Color.WHITE, 0)); _wood.position = Vector2(17, 27); add_child(_wood)
	var specs := [["bag", "bag", func(): open_bag()], ["list", "list", func(): open_goals()], ["map", "map", func(): open_map()], ["pause", "pause", func(): open_pause()]]
	for sp in specs:
		var b2 := Button.new(); b2.focus_mode = Control.FOCUS_NONE; b2.custom_minimum_size = Vector2(22, 22)
		b2.icon = SArt.icon(sp[0]) if sp[0] != "pause" else Icons.tex("pause"); b2.pressed.connect(sp[2])
		_style(b2, false); add_child(b2); _top_right.append(b2)
	_strip = PanelContainer.new(); var sb := UI.box(Color(0.06, 0.09, 0.13, 0.82), Color(1, 1, 1, 0.22), 1, 3); sb.set_corner_radius_all(4)
	_strip.add_theme_stylebox_override("panel", sb); _strip.visible = false; add_child(_strip)
	_strip_row = HBoxContainer.new(); _strip_row.add_theme_constant_override("separation", 5); _strip.add_child(_strip_row)
	_zone = UI.outlined(UI.label("", 12, Color.WHITE, 1), Color(0, 0, 0, 0.8), 4); _zone.modulate.a = 0.0; add_child(_zone)
	_touch_on = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	_make_touch()
	get_viewport().size_changed.connect(_layout)
	_layout(); refresh()
	if not s.Z.told.has("intro"):
		s.Z.told["intro"] = 1
		show_intro()

func _style(b: Button, sel: bool) -> void:
	var bg := Color(0.07, 0.1, 0.15, 0.78)
	var bd := Color("#ffd23f") if sel else Color(1, 1, 1, 0.25)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sbx := UI.box(bg.lightened(0.15) if st == "hover" else bg, bd, 2 if sel else 1, 0)
		sbx.set_corner_radius_all(3)
		b.add_theme_stylebox_override(st, sbx)

func refresh() -> void:
	if _slots.is_empty(): return
	var held := s.item
	for i in 6:
		var b: Button = _slots[i]
		_style(b, s.tool == i)
		var l: Label = _counts[i]
		l.text = ""
		match i:
			3:
				b.icon = SArt.icon("bucketfull" if int(s.Z.water) > 0 else "bucket")
				if int(s.Z.water) > 0: l.text = str(int(s.Z.water))
			4: l.text = str(s.fence_stock())
			5:
				b.icon = SArt.item_icon(held) if held != "" else SArt.icon("bag")
				b.modulate = Color.WHITE if held != "" else Color(1, 1, 1, 0.45)
				if held != "": l.text = str(s.inv(held))
	_wood.text = str(s.inv("wood"))

func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	for i in _top_right.size(): (_top_right[i] as Control).position = Vector2(vs.x - 4 - (_top_right.size() - i) * 23, 4)
	_strip.position = Vector2(roundf((vs.x - _strip.size.x) / 2.0), 30)
	_zone.size = Vector2(vs.x, 16); _zone.position = Vector2(0, vs.y * 0.2)
	for b in _touch:
		b.visible = _touch_on
		match b.get_meta("name"):
			"s_left": b.position = Vector2(6, vs.y - 54)
			"s_right": b.position = Vector2(58, vs.y - 54)
			"s_up": b.position = Vector2(32, vs.y - 84)
			"s_down": b.position = Vector2(32, vs.y - 28)
			"s_use": b.position = Vector2(vs.x - 58, vs.y - 62)
			"s_next": b.position = Vector2(vs.x - 36, vs.y - 100)

func _process(_dt: float) -> void:
	if _strip.visible: _strip.position = Vector2(roundf((get_viewport().get_visible_rect().size.x - _strip.size.x) / 2.0), 30)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not _touch_on: _touch_on = true; _layout()
	elif (e is InputEventKey or e is InputEventJoypadButton) and _touch_on: _touch_on = false; _layout()
	if _m != null and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		close_modal(); get_viewport().set_input_as_handled()

func _circle(sz: int, ic: Texture2D = null, arrow := "") -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var r := sz * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			if d < r - 1.0: img.set_pixel(x, y, Color(0.07, 0.1, 0.15, 0.5))
			elif d < r: img.set_pixel(x, y, Color(1, 1, 1, 0.45))
	if arrow != "":
		var v := {"s_left": Vector2(-1, 0), "s_right": Vector2(1, 0), "s_up": Vector2(0, -1), "s_down": Vector2(0, 1)}[arrow] as Vector2
		var c := Vector2(r, r)
		var perp := Vector2(-v.y, v.x)
		for k in range(0, 8):
			var w := 7 - k
			for j in range(-w, w + 1):
				var p := c + v * (k - 3) * 1.0 + perp * j * 1.0 - v * 0.0
				var px := int(p.x); var py := int(p.y)
				if px >= 0 and py >= 0 and px < sz and py < sz: img.set_pixel(px, py, Color(1, 1, 1, 0.8))
	elif ic != null:
		var im := ic.get_image()
		img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i((sz - im.get_width()) / 2, (sz - im.get_height()) / 2))
	return ImageTexture.create_from_image(img)

func _make_touch() -> void:
	for spec in [["s_left", 28, "s_left"], ["s_right", 28, "s_right"], ["s_up", 28, "s_up"], ["s_down", 28, "s_down"], ["s_use", 50, ""], ["s_next", 26, ""]]:
		var b := TouchScreenButton.new()
		var ic: Texture2D = SArt.icon("hand") if spec[0] == "s_use" else (SArt.icon("bag") if spec[0] == "s_next" else null)
		b.texture_normal = _circle(spec[1], ic, spec[2]); b.action = spec[0]; b.passby_press = spec[2] != ""
		var sh := RectangleShape2D.new(); sh.size = Vector2(spec[1], spec[1]); b.shape = sh; b.shape_centered = false
		b.set_meta("name", spec[0]); b.set_meta("sz", spec[1])
		b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS; b.visible = false
		add_child(b); _touch.append(b)

func touch_hit(p: Vector2) -> bool:
	if not _touch_on: return false
	for b in _touch:
		var sz := float(b.get_meta("sz"))
		if Rect2(b.position - Vector2(6, 6), Vector2(sz + 12, sz + 12)).has_point(p): return true
	return false

# ---------------------------------------------------------------- the strip of what a home needs
func set_pen(h) -> void:
	if h == null or h.get("ck") == null:
		_strip.visible = false; _strip_sig = ""; return
	var ck: Dictionary = h.ck
	var sig := str(h.an) + str(h.arrived)
	for q in ck.list: sig += "|%s%d%d" % [q.ic, int(q.have), 1 if q.ok else 0]
	if sig == _strip_sig: return
	_strip_sig = sig
	for c in _strip_row.get_children():
		_strip_row.remove_child(c); c.queue_free()
	_strip.reset_size()
	var pic := TextureRect.new(); pic.texture = Icons.baby(h.an) if not bool(h.grown) else Icons.baby(h.an); pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(26, 20); _strip_row.add_child(pic)
	if bool(h.arrived):
		var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 0); _strip_row.add_child(hb)
		for k in 10:
			var hr := TextureRect.new(); hr.texture = Icons.tex("heart"); hr.modulate = Color.WHITE if k < int(ck.happy) else Color(0.3, 0.3, 0.35, 0.8)
			hr.custom_minimum_size = Vector2(8, 8); hr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; hb.add_child(hr)
		_strip.visible = true; return
	for q in ck.list: _strip_row.add_child(_req_cell(q, false))
	_strip.visible = true

func _req_tex(q: Dictionary) -> Texture2D:
	if str(q.kind) == "o": return SArt.obj_icon(str(q.ic))
	return SArt.item_icon(str(q.ic))

func _req_cell(q: Dictionary, big: bool) -> Control:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 1)
	var ic := TextureRect.new(); ic.texture = _req_tex(q); ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; ic.custom_minimum_size = Vector2(20, 18)
	ic.modulate = Color.WHITE if bool(q.ok) else Color(1, 1, 1, 0.55)
	hb.add_child(ic)
	if int(q.need) > 0:
		var l := UI.outlined(UI.label("%d/%d" % [mini(int(q.have), int(q.need)), int(q.need)], 8, Color("#9ae67a") if bool(q.ok) else Color.WHITE, 0), Color.BLACK, 3)
		hb.add_child(l)
	else:
		var tk := TextureRect.new(); tk.texture = SArt.icon("tick") if bool(q.ok) else Icons.tex("cross"); tk.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tk.custom_minimum_size = Vector2(9, 9); hb.add_child(tk)
	return hb

func zone_toast(z: String) -> void:
	_zone.text = str(SD.ZONE_NAMES[z]); _zone.modulate.a = 1.0
	if _zone_tw: _zone_tw.kill()
	_zone_tw = create_tween(); _zone_tw.tween_interval(1.6); _zone_tw.tween_property(_zone, "modulate:a", 0.0, 1.2)
	if not s.Z.told.has("z_" + z):
		s.Z.told["z_" + z] = 1
		Data.speak(str(SD.ZONE_NAMES[z]))

# ---------------------------------------------------------------- cards
func any_open() -> bool: return _m != null

func _modal() -> VBoxContainer:
	close_modal(false)
	_m = CanvasLayer.new(); _m.layer = 30; add_child(_m)
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.04, 0.08, 0.55); dim.set_anchors_preset(Control.PRESET_FULL_RECT); _m.add_child(dim)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _m.add_child(c)
	var p := UI.panel(); p.add_theme_stylebox_override("panel", UI.box(Color("#d8d1bc"), Color.BLACK, 3, 6)); c.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); p.add_child(v)
	s.busy = true
	return v

func close_modal(release: bool = true) -> void:
	if _m: _m.queue_free(); _m = null
	if release:
		s.busy = false; s.use_t = 0.3
		s.auto_tgt = null
		s.eval_t = 0.0
		refresh()

func _head(v: VBoxContainer, tex: Texture2D, title: String) -> void:
	var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_theme_constant_override("separation", 5); v.add_child(hb)
	if tex != null:
		var t := TextureRect.new(); t.texture = tex; t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; hb.add_child(t)
	if title != "":
		var tl := UI.label(title, 12, Color("#5a3a00")); tl.autowrap_mode = TextServer.AUTOWRAP_OFF; hb.add_child(tl)

func _done_btn(v: VBoxContainer, text: String = "OK") -> Button:
	var b := UI.button(text, 70, 20); b.pressed.connect(func(): Sfx.play("click"); close_modal())
	var c := CenterContainer.new(); c.add_child(b); v.add_child(c)
	return b

func show_intro() -> void:
	var v := _modal()
	_head(v, null, "Build homes for the animals")
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 6); v.add_child(row)
	for k in ["axe", "wood", ">", "fence", "pen", ">", "sign", "baby", ">", "heart"]:
		if k == ">":
			row.add_child(UI.label(">", 12, Color("#7a5a30")))
			continue
		var t := TextureRect.new(); t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; t.custom_minimum_size = Vector2(22, 22)
		t.texture = Icons.baby("fox") if k == "baby" else (Icons.tex("heart") if k == "heart" else SArt.item_icon(k))
		row.add_child(t)
	var l := UI.label("Chop trees. Fence a pen. Put up a sign. Then give the animal what it needs.", 9)
	l.custom_minimum_size = Vector2(240, 0); v.add_child(l)
	var b := _done_btn(v, "Let's go!")
	b.grab_focus()
	Data.speak("Chop trees. Fence a pen. Put up a sign. Then give the animal what it needs.")

# ----- pen card
func open_pen(h: Dictionary) -> void:
	s.eval_hab(h)
	var ck: Dictionary = h.ck
	var A: Dictionary = Data.animals[h.an]
	var v := _modal()
	var top := HBoxContainer.new(); top.alignment = BoxContainer.ALIGNMENT_CENTER; top.add_theme_constant_override("separation", 8); v.add_child(top)
	var pic := TextureRect.new(); pic.texture = Icons.baby(h.an); pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; pic.custom_minimum_size = Vector2(44, 36); top.add_child(pic)
	var vb := VBoxContainer.new(); top.add_child(vb)
	vb.add_child(UI.label(str(A.name if bool(h.grown) else A.baby).capitalize() if false else str(A.name), 13, Color("#5a3a00"), 0))
	var hr := HBoxContainer.new(); hr.add_theme_constant_override("separation", 0); vb.add_child(hr)
	for k in 10:
		var t := TextureRect.new(); t.texture = Icons.tex("heart"); t.modulate = Color.WHITE if k < int(ck.happy) else Color(0.35, 0.35, 0.4, 0.7)
		t.custom_minimum_size = Vector2(8, 8); t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; hr.add_child(t)
	var grid := GridContainer.new(); grid.columns = 3; grid.add_theme_constant_override("h_separation", 14); grid.add_theme_constant_override("v_separation", 4); v.add_child(grid)
	for q in ck.list: grid.add_child(_req_cell(q, true))
	var tip := UI.label("", 9, Color("#3a3a3a")); tip.custom_minimum_size = Vector2(250, 0); v.add_child(tip)
	var info := UI.label("", 9, Color("#3a5a2a"))
	info.custom_minimum_size = Vector2(250, 0)
	if bool(h.arrived): info.text = str(A.fact)
	v.add_child(info)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 8); v.add_child(row)
	var bh := Button.new(); bh.custom_minimum_size = Vector2(30, 22); bh.icon = Icons.tex("bulb"); bh.theme = UI.theme(); row.add_child(bh)
	bh.pressed.connect(func():
		var nx = null
		for q in ck.list: if not bool(q.ok): nx = q; break
		if nx == null: tip.text = "All done! Look after them."; Data.speak("All done!"); return
		tip.text = str(nx.tip); Sfx.play("hint"); Data.speak(str(nx.tip)))
	var bs := Button.new(); bs.custom_minimum_size = Vector2(30, 22); bs.icon = Icons.tex("speaker"); bs.theme = UI.theme(); row.add_child(bs)
	bs.pressed.connect(func(): Data.speak("%s. %s" % [str(A.name), str(A.fact)], true))
	var ok := UI.button("OK", 60, 22); ok.pressed.connect(func(): Sfx.play("click"); close_modal()); row.add_child(ok)
	ok.grab_focus()

# ----- choosing an animal for a new sign
func open_picker(tx: int, ty: int) -> void:
	var v := _modal()
	_head(v, SArt.item_icon("sign"), "Who will live here?")
	var free: Array = []
	for id in SD.animals(): if s.hab_for(id) == null: free.append(id)
	free.sort_custom(func(a, b): return int(Data.save.rescued.has(a)) > int(Data.save.rescued.has(b)))
	var foot := UI.label(" ", 10, Color("#5a3a00"), 0); foot.autowrap_mode = TextServer.AUTOWRAP_OFF; foot.custom_minimum_size = Vector2(200, 0)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(290, 92); sc.follow_focus = true; v.add_child(sc)
	var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 2); g.add_theme_constant_override("v_separation", 2); sc.add_child(g)
	var first: Button = null
	for id in free:
		var b := UI.button("", 46, 34); b.icon = Icons.baby(id); b.expand_icon = false; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if Data.save.rescued.has(id):
			var hh := TextureRect.new(); hh.texture = Icons.tex("heart"); hh.position = Vector2(36, 2); hh.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(hh)
		var nm: String = str(Data.animals[id].name)
		b.focus_entered.connect(func(): foot.text = nm)
		b.mouse_entered.connect(func(): foot.text = nm)
		b.pressed.connect(func():
			Sfx.play("pop"); close_modal(); var h := s.create_hab(id, tx, ty); open_pen(h); Data.speak(nm))
		g.add_child(b)
		if first == null: first = b
	var bot := HBoxContainer.new(); bot.add_theme_constant_override("separation", 6); v.add_child(bot); bot.add_child(foot)
	var cb := UI.button("Cancel", 60, 20); cb.pressed.connect(func(): s.cancel_sign(tx, ty); close_modal()); bot.add_child(cb)
	if first: first.grab_focus()
	else: cb.grab_focus()

# ----- all the animals
func open_goals() -> void:
	var v := _modal()
	var done := 0
	for h in s.habs: if bool(h.arrived): done += 1
	_head(v, Icons.tex("paw"), "%d / %d" % [done, SD.animals().size()])
	var foot := UI.label(" ", 10, Color("#5a3a00"), 0); foot.autowrap_mode = TextServer.AUTOWRAP_OFF; foot.custom_minimum_size = Vector2(200, 0)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(290, 92); sc.follow_focus = true; v.add_child(sc)
	var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 2); g.add_theme_constant_override("v_separation", 2); sc.add_child(g)
	var first: Button = null
	for id in SD.animals():
		var h = s.hab_for(id)
		var b := UI.button("", 46, 34); b.expand_icon = false; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon = Icons.baby_shadow(id) if h == null else Icons.baby(id)
		if h != null and bool(h.arrived):
			var tk := TextureRect.new(); tk.texture = SArt.icon("tick"); tk.position = Vector2(36, 2); tk.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(tk)
		var nm: String = str(Data.animals[id].name) if h != null else "?"
		b.focus_entered.connect(func(): foot.text = nm)
		b.mouse_entered.connect(func(): foot.text = nm)
		b.pressed.connect(func():
			Sfx.play("click")
			if h != null: close_modal(); open_pen(h)
			else: Sfx.play("nope"))
		g.add_child(b)
		if first == null: first = b
	var bot := HBoxContainer.new(); bot.add_theme_constant_override("separation", 6); v.add_child(bot); bot.add_child(foot)
	var okb := UI.button("OK", 60, 20); okb.pressed.connect(func(): Sfx.play("click"); close_modal()); bot.add_child(okb)
	if first: first.grab_focus()

# ----- the bag
func open_bag() -> void:
	var v := _modal()
	var tabs := HBoxContainer.new(); tabs.alignment = BoxContainer.ALIGNMENT_CENTER; tabs.add_theme_constant_override("separation", 6); v.add_child(tabs)
	var t0 := Button.new(); t0.custom_minimum_size = Vector2(40, 22); t0.icon = SArt.icon("bag"); t0.theme = UI.theme(); tabs.add_child(t0)
	var t1 := Button.new(); t1.custom_minimum_size = Vector2(40, 22); t1.icon = SArt.icon("wood"); t1.theme = UI.theme(); tabs.add_child(t1)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(300, 92); sc.follow_focus = true; v.add_child(sc)
	_bag_box = GridContainer.new(); _bag_box.columns = 7; _bag_box.add_theme_constant_override("h_separation", 2); _bag_box.add_theme_constant_override("v_separation", 2); sc.add_child(_bag_box)
	var fh := HBoxContainer.new(); fh.add_theme_constant_override("separation", 4); v.add_child(fh)
	_bag_foot = UI.label(" ", 10, Color("#5a3a00")); _bag_foot.custom_minimum_size = Vector2(120, 0); _bag_foot.autowrap_mode = TextServer.AUTOWRAP_OFF; fh.add_child(_bag_foot)
	_bag_cost = HBoxContainer.new(); _bag_cost.add_theme_constant_override("separation", 3); fh.add_child(_bag_cost)
	var cb := UI.button("OK", 50, 20); fh.add_child(cb)
	cb.pressed.connect(func(): Sfx.play("click"); close_modal())
	t0.pressed.connect(func(): _bag_tab = 0; _bag_fill())
	t1.pressed.connect(func(): _bag_tab = 1; _bag_fill())
	_bag_fill()

func _bag_fill(focus_key: String = "") -> void:
	for c in _bag_box.get_children(): c.queue_free()
	var first: Button = null
	var keys: Array = []
	if _bag_tab == 0:
		for k in SD.BAG_ORDER: if s.inv(k) > 0: keys.append(k)
	else:
		for k in SD.BAG_ORDER: if SD.recipe(k) != null: keys.append(k)
	if keys.is_empty():
		_bag_box.add_child(UI.label("Empty", 10))
	var want: Button = null
	for k in keys:
		var b := UI.button("", 42, 22); b.icon = SArt.item_icon(k); b.expand_icon = false
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var R = SD.recipe(k)
		if _bag_tab == 0:
			b.text = str(s.inv(k)); b.add_theme_font_size_override("font_size", 9)
		else:
			var can := true
			for m in R.need: if s.inv(str(m)) < int(R.need[m]): can = false
			b.modulate = Color.WHITE if can else Color(1, 1, 1, 0.45)
			b.text = "x%d" % int(R.gives) if int(R.gives) > 1 else ""
		var kk: String = k
		b.focus_entered.connect(func(): _bag_info(kk))
		b.mouse_entered.connect(func(): _bag_info(kk))
		b.pressed.connect(func():
			if _bag_tab == 0:
				s.hold(kk)
				if kk != "wood": close_modal()
			else:
				if s.craft(kk): _bag_fill(kk))
		_bag_box.add_child(b)
		if first == null: first = b
		if kk == focus_key: want = b
	var fb: Button = want if want != null else first
	if fb: fb.call_deferred("grab_focus")

func _bag_info(k: String) -> void:
	_bag_foot.text = SD.item_name(k)
	for c in _bag_cost.get_children(): c.queue_free()
	if _bag_tab == 1:
		var R = SD.recipe(k)
		for m in R.need:
			var ic := TextureRect.new(); ic.texture = SArt.item_icon(str(m)); ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; _bag_cost.add_child(ic)
			var ok: bool = s.inv(str(m)) >= int(R.need[m])
			_bag_cost.add_child(UI.outlined(UI.label("%d" % int(R.need[m]), 9, Color("#2a7a2a") if ok else Color("#b03030"), 0), Color(1, 1, 1, 0.0), 0))

# ----- the island map
func open_map() -> void:
	var v := _modal()
	var img := Image.create(SD.N, SD.N, false, Image.FORMAT_RGBA8)
	for y in SD.N:
		for x in SD.N:
			var i := y * SD.N + x
			var g := int(s.gnd[i])
			var c := SArt.tile_color(g, 1) if g == SD.G_WATER else SArt.tile_color(g)
			var on := s.oname(i)
			if on in ["tree", "fruit", "palm", "pine", "birch"]: c = c.darkened(0.3)
			elif on == "fence" or on == "gate": c = Color("#7a4f2a")
			img.set_pixel(x, y, c)
	var tr := TextureRect.new(); tr.texture = ImageTexture.create_from_image(img); tr.custom_minimum_size = Vector2(SD.N * 1.5, SD.N * 1.5); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE; tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; tr.mouse_filter = Control.MOUSE_FILTER_STOP
	var wrap := CenterContainer.new(); wrap.add_child(tr); v.add_child(wrap)
	var mk := Control.new(); mk.mouse_filter = Control.MOUSE_FILTER_IGNORE; mk.custom_minimum_size = tr.custom_minimum_size; tr.add_child(mk)
	mk.draw.connect(func():
		for h in s.habs:
			var p := Vector2(h.x, h.y) * 1.5
			mk.draw_rect(Rect2(p - Vector2(1, 1), Vector2(5, 5)), Color.BLACK)
			mk.draw_rect(Rect2(p, Vector2(3, 3)), Color("#ffd23f") if bool(h.arrived) else Color.WHITE)
		var me := s.tile_of(s.pos)
		var pp := Vector2(me.x, me.y) * 1.5
		var r := 3.0 + sin(s.t * 6.0) * 1.0
		mk.draw_circle(pp + Vector2(1, 1), r + 1.0, Color.BLACK); mk.draw_circle(pp + Vector2(1, 1), r, Color("#ff5a7a")))
	tr.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var tile := Vector2i(int(e.position.x / 1.5), int(e.position.y / 1.5))
			close_modal(); s.travel(tile))
	var cc := CenterContainer.new(); var cb := UI.button("OK", 60, 20); cc.add_child(cb); v.add_child(cc)
	cb.pressed.connect(func(): Sfx.play("click"); close_modal())
	cb.grab_focus()
	var redraw := Timer.new(); redraw.wait_time = 0.1; redraw.autostart = true; redraw.timeout.connect(func(): mk.queue_redraw()); _m.add_child(redraw)

# ----- pause
func open_pause() -> void:
	var v := _modal()
	v.add_child(UI.label("PAUSED", 14))
	var b1 := UI.button("Keep playing", 170, 22); b1.pressed.connect(func(): close_modal()); v.add_child(b1)
	var b2 := UI.button("Reading aloud: %s" % ("ON" if Data.read_aloud else "OFF"), 170, 22)
	b2.pressed.connect(func(): Data.read_aloud = not Data.read_aloud; b2.text = "Reading aloud: %s" % ("ON" if Data.read_aloud else "OFF"); Data.write_save()); v.add_child(b2)
	var bv := UI.button("Voice: %s" % ("Aled" if Data.welsh_voice else "Clear"), 170, 22)
	bv.pressed.connect(func(): Data.set_welsh(not Data.welsh_voice); bv.text = "Voice: %s" % ("Aled" if Data.welsh_voice else "Clear"); Data.speak("Hello! Let's look after the animals.", true)); v.add_child(bv)
	var b3 := UI.button("Sound: %s" % ("OFF" if Sfx.muted else "ON"), 170, 22)
	b3.pressed.connect(func(): Sfx.muted = not Sfx.muted; b3.text = "Sound: %s" % ("OFF" if Sfx.muted else "ON")); v.add_child(b3)
	var b4 := UI.button("Back to the main menu", 170, 22); b4.pressed.connect(func(): s.exit_to_menu()); v.add_child(b4)
	b1.grab_focus()
