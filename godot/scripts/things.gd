extends Node2D
## Everything small that is drawn with code: treasure, clues, Ranger Signs, the gate, the tent glow,
## search prompts, hopping critters and dust. Redrawn every frame.
var lv

func _px(c: String, x: float, y: float, w: float, h: float) -> void:
	draw_rect(Rect2(x, y, w, h), Color(c))

func _draw() -> void:
	var t: float = lv.t
	var W: Dictionary = lv.W
	var c0: float = lv.cam_x - lv.view_w * 0.5 - 24
	var c1: float = lv.cam_x + lv.view_w * 0.5 + 24
	# a soft shadow under the ranger that shrinks while jumping
	var P: Node2D = lv.P
	var gyp: float = lv.floor_at(P.position.x, P.position.y - 2.0)
	var lift := clampf((gyp - P.position.y) / 60.0, 0.0, 1.0)
	var sw := 12.0 * (1.0 - lift * 0.6)
	draw_rect(Rect2(P.position.x - sw * 0.5, gyp - 1.0, sw, 2.0), Color(0, 0, 0, 0.22 * (1.0 - lift * 0.7)))
	draw_rect(Rect2(P.position.x - sw * 0.35, gyp - 1.0, sw * 0.7, 2.0), Color(0, 0, 0, 0.1))
	# treasure
	for i in W.gems.size():
		var g = W.gems[i]
		if g.got or g.x < c0 or g.x > c1: continue
		var y: float = g.y + sin(t * 3.0 + i) * 1.6
		var gl := 0.5 + 0.5 * sin(t * 2.0 + i)
		draw_circle(Vector2(g.x, y), 9.0, Color(0.5, 0.95, 1.0, 0.07 + gl * 0.05))
		draw_circle(Vector2(g.x, y), 6.0, Color(0.6, 1.0, 1.0, 0.08 + gl * 0.06))
		draw_colored_polygon(PackedVector2Array([Vector2(g.x, y - 5), Vector2(g.x + 4, y), Vector2(g.x, y + 5), Vector2(g.x - 4, y)]), Color("#3fc5e8"))
		draw_colored_polygon(PackedVector2Array([Vector2(g.x, y - 5), Vector2(g.x + 1, y - 1), Vector2(g.x - 4, y)]), Color("#a8f4ff"))
		var tw := fmod(t * 0.7 + i * 0.37, 1.0)
		if tw < 0.12:
			var a := sin(tw / 0.12 * PI)
			draw_rect(Rect2(g.x + 2, y - 7, 1, 5), Color(1, 1, 1, a)); draw_rect(Rect2(g.x, y - 5, 5, 1), Color(1, 1, 1, a))
	# clues
	for q in W.clues:
		if q.x < c0 or q.x > c1 or lv.st.status != "lost": continue
		var used: bool = q.got
		var y: float = lv.gyc(q.col)
		var x: float = q.x
		var c := "#3c281480" if used else "#5a3a1a"
		if q.kind == 0:
			for d in [[-6, -2], [-1, -4], [4, -2]]:
				_px(c, x + d[0], y + d[1], 3, 2); _px(c, x + d[0], y + d[1] - 2, 1, 1); _px(c, x + d[0] + 2, y + d[1] - 2, 1, 1)
		elif q.kind == 1:
			_px(c if used else "#f0e8d8", x - 3, y - 4, 6, 3); _px(c if used else "#d8ccb0", x - 2, y - 6, 3, 2)
		else:
			_px(c if used else "#4bb043", x - 4, y - 3, 7, 3); _px(c if used else "#8fd060", x - 3, y - 4, 3, 1)
		if not used and int(t * 2 + q.col) % 2 == 0: _px("#ffe27a", x - 1, y - 14, 2, 4); _px("#ffe27a", x - 1, y - 9, 2, 2)
	# Ranger Signs
	for q in W.qs:
		if q.x < c0 or q.x > c1: continue
		var y: float = lv.gyc(q.col)
		var x: float = q.x
		var col := "#4aa343" if q.done else "#3f8fdc"
		_px("#7a5a34", x - 1, y - 13, 2, 13)
		_px(col, x - 7, y - 23, 14, 11); _px(Color(col).darkened(0.3).to_html(), x - 7, y - 13, 14, 1)
		if q.done:
			_px("#fff", x - 3, y - 18, 2, 2); _px("#fff", x - 1, y - 16, 2, 2); _px("#fff", x + 1, y - 18, 2, 2); _px("#fff", x + 3, y - 20, 2, 2)
		else:
			_px("#fff", x - 2, y - 21, 4, 1); _px("#fff", x + 2, y - 20, 1, 2); _px("#fff", x, y - 18, 2, 1); _px("#fff", x, y - 17, 1, 1); _px("#fff", x, y - 15, 1, 1)
	# the gate
	var gx: float = W.gate_col * 16
	var gy: float = lv.gyc(W.gate_col)
	_px("#8d9199", gx - 5, gy - 30, 6, 30); _px("#8d9199", gx + 15, gy - 30, 6, 30); _px("#a2a6ae", gx - 5, gy - 38, 26, 9)
	_px("#7a7e86", gx - 5, gy - 18, 6, 1); _px("#7a7e86", gx + 15, gy - 12, 6, 1); _px("#7a7e86", gx + 7, gy - 38, 1, 9)
	if lv.st.gate_open:
		_px("#4aa343", gx + 3, gy - 36, 10, 6); _px("#fff", gx + 5, gy - 33, 2, 2); _px("#fff", gx + 7, gy - 32, 2, 1); _px("#fff", gx + 9, gy - 35, 2, 3)
	else:
		for k in 4: _px("#c79a5a", gx + 1, gy - 26 + k * 7, 14, 3)
		_px("#e5c23a", gx + 3, gy - 37, 10, 8); _px("#3a2a1a", gx + 7, gy - 35, 2, 3); _px("#3a2a1a", gx + 7, gy - 31, 2, 1)
	# carry-me-here arrow over the Safe Tent
	if lv.st.status == "carried":
		var tx: float = lv.tent_x()
		var ty: float = lv.gy(tx) - 38 + sin(t * 5.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 6, ty - 8), Vector2(tx + 6, ty - 8), Vector2(tx, ty)]), Color("#ffe27a"))
	# search prompt
	if lv.near_spot != null or lv.near_sign != null:
		var px_: float = lv.near_spot.x if lv.near_spot != null else lv.near_sign.x
		var col: int = lv.near_spot.col if lv.near_spot != null else lv.near_sign.col
		var ph: float = 14.0 if lv.near_spot != null else 28.0
		var by: float = lv.gyc(col) - ph - 12 + sin(t * 6.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(px_ - 5, by - 6), Vector2(px_ + 5, by - 6), Vector2(px_, by + 1)]), Color.WHITE)
		draw_rect(Rect2(px_ - 1, by - 11, 3, 4), Color.WHITE)
	# critters that hop out of hiding places
	for cr in lv.critters: _critter(cr)
	# dust and sparkles
	for f in lv.fx:
		var a: float = clampf(f.life / f.ttl, 0.0, 1.0)
		var col: Color = f.col; col.a = a
		draw_rect(Rect2(f.p.x, f.p.y, f.size, f.size), col)
	# floating icons (+3 treasure, hearts) and thought bubbles
	var font := ThemeDB.fallback_font
	for pp in lv.pops:
		var a: float = clampf(pp.life / 0.5, 0.0, 1.0)
		var tex: Texture2D = pp.tex
		var pos: Vector2 = pp.p - Vector2(tex.get_width() * 0.5, tex.get_height() * 0.5)
		if pp.get("n", "") != "":
			var w := font.get_string_size(pp.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			pos.x -= (w + 2.0) * 0.5
			draw_string_outline(font, pos + Vector2(tex.get_width() + 2.0, 7), pp.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0, 0, 0, a))
			draw_string(font, pos + Vector2(tex.get_width() + 2.0, 7), pp.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, a))
		draw_texture(tex, pos.round(), Color(1, 1, 1, a))
	for b in lv.bubbles:
		var a: float = clampf(b.life / 0.4, 0.0, 1.0)
		var tex: Texture2D = b.tex
		var sz := Vector2(tex.get_width() + 8, tex.get_height() + 7)
		var o: Vector2 = (b.p - Vector2(sz.x * 0.5, sz.y + 6.0)).round()
		var bg := Color(1, 1, 1, 0.92 * a); var ln := Color(0.1, 0.1, 0.12, a)
		draw_rect(Rect2(o - Vector2(1, 1), sz + Vector2(2, 2)), ln); draw_rect(Rect2(o, sz), bg)
		draw_rect(Rect2(o.x + sz.x * 0.5 - 2, o.y + sz.y, 4, 2), bg); draw_rect(Rect2(o.x + sz.x * 0.5 - 1, o.y + sz.y + 2, 2, 2), bg)
		draw_texture(tex, o + Vector2(4, 4), Color(1, 1, 1, a))
		if b.get("lock", false): draw_texture(Icons.tex("lock"), o + Vector2(sz.x - 3, -4), Color(1, 1, 1, a))

func _critter(c: Dictionary) -> void:
	var x: float = c.x; var y: float = c.y
	match c.kind:
		"butterfly":
			var w := int(c.t * 14) % 2
			_px("#ff9ad0", x - 4, y - 2 - w, 4, 3 + w); _px("#ff9ad0", x + 1, y - 2 - w, 4, 3 + w); _px("#5a2a4a", x, y - 1, 1, 3)
		"bird":
			_px("#5aa0ff", x - 3, y - 4, 6, 4); _px("#ffd23f", x + 3, y - 3, 2, 1); _px("#2a4a8a", x - 3 - int(c.t * 12) % 2, y - 5, 3, 1)
		"snail":
			_px("#c79a5a", x - 4, y - 2, 8, 2); _px("#8a5a2a", x - 2, y - 6, 5, 4); _px("#c79a5a", x + 3, y - 4, 1, 3)
		"frog":
			_px("#4bb043", x - 4, y - 4, 8, 4); _px("#fff", x - 3, y - 6, 2, 2); _px("#fff", x + 1, y - 6, 2, 2); _px("#16161c", x - 2, y - 6, 1, 1); _px("#16161c", x + 2, y - 6, 1, 1)
		"rabbit":
			_px("#d8d0c8", x - 4, y - 5, 8, 5); _px("#d8d0c8", x + 1, y - 10, 2, 5); _px("#d8d0c8", x - 2, y - 10, 2, 5); _px("#fff", x - 5, y - 3, 2, 2)
		"crab":
			_px("#e5603a", x - 4, y - 4, 8, 4); _px("#e5603a", x - 6, y - 7, 2, 3); _px("#e5603a", x + 4, y - 7, 2, 3)
		"lizard":
			_px("#8fb34a", x - 5, y - 3, 10, 3); _px("#8fb34a", x + 4, y - 4, 3, 3); _px("#8fb34a", x - 9, y - 2, 4, 1)
		_:
			_px("#c8c0b0", x - 3, y - 4, 6, 4)
