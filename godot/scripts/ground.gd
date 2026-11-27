extends Node2D
## The ground, drawn once. Tile tops and earth below, with a lit top edge, soft shadows at the
## foot of every step, pebbles, roots and the odd fossil in the soil, and soft shadows under
## everything standing on the ground.
var lv

static func _r(a: int, b: int) -> float:
	return fmod(absf(sin(a * 12.9898 + b * 78.233) * 43758.5453), 1.0)

func _draw() -> void:
	var W: Dictionary = lv.W
	var h: PackedInt32Array = W.h
	var N: int = W.N
	var top := Data.tile_side(lv.bid)
	var under := Data.tile_under(lv.bid)
	var uimg := under.get_image()
	var soil := uimg.get_pixel(8, 8) if uimg else Color(0.4, 0.3, 0.2)
	var timg := top.get_image()
	var lip := timg.get_pixel(8, 1) if timg else Color(0.5, 0.8, 0.4)
	var deep := soil.darkened(0.82)
	for c in N:
		var y: int = WorldGen.GB + h[c] * 16
		var x := c * 16
		draw_texture(top, Vector2(x, y))
		for k in range(1, 9): draw_texture(under, Vector2(x, y + k * 16))
		# soil gets darker the deeper it goes
		for k in 10:
			draw_rect(Rect2(x, y + 16 + k * 12, 16, 12), Color(0, 0, 0, 0.05 + k * 0.055))
		draw_rect(Rect2(x, y + 9 * 16, 16, 400), deep)
		# lit top lip
		draw_rect(Rect2(x, y, 16, 1), lip.lightened(0.35))
		# pebbles, roots and fossils
		for k in 3:
			var r := _r(c, k)
			if r < 0.55:
				var px := x + int(_r(c, k + 7) * 13.0); var py := y + 20 + int(_r(c, k + 3) * 70.0)
				var pc := soil.lightened(0.18) if r < 0.3 else soil.darkened(0.25)
				draw_rect(Rect2(px, py, 3, 2), pc); draw_rect(Rect2(px, py + 2, 3, 1), pc.darkened(0.3))
		if _r(c, 21) < 0.18:
			var rx := x + 4 + int(_r(c, 22) * 8.0)
			var rc := soil.darkened(0.35)
			for k in 7: draw_rect(Rect2(rx + int(sin(k * 0.9) * 2.0), y + 9 + k * 2, 1, 2), rc)
		if _r(c, 31) < 0.03:
			var fx_ := x + 3; var fy := y + 60
			var bone := Color("#e8dcc0").darkened(0.15)
			draw_rect(Rect2(fx_, fy, 9, 2), bone); draw_rect(Rect2(fx_ - 1, fy - 1, 2, 4), bone); draw_rect(Rect2(fx_ + 8, fy - 1, 2, 4), bone)
		# step edges: light on the left face, shadow at the foot of a taller neighbour
		if c > 0 and h[c - 1] > h[c]:
			draw_rect(Rect2(x, y, 1, (h[c - 1] - h[c]) * 16), Color(1, 1, 1, 0.16))
		if c < N - 1 and h[c + 1] > h[c]:
			draw_rect(Rect2(x + 15, y, 1, (h[c + 1] - h[c]) * 16), Color(0, 0, 0, 0.25))
		if c > 0 and h[c - 1] < h[c]:
			for k in 6: draw_rect(Rect2(x + k, y, 1, 3), Color(0, 0, 0, 0.18 - k * 0.03))
		if c < N - 1 and h[c + 1] < h[c]:
			for k in 6: draw_rect(Rect2(x + 15 - k, y, 1, 3), Color(0, 0, 0, 0.18 - k * 0.03))
	for p in W.plats:
		for k in p.len:
			var x: int = p.x0 + k * 16
			draw_texture_rect_region(top, Rect2(x, p.y, 16, 9), Rect2(0, 0, 16, 9))
			draw_rect(Rect2(x, p.y, 16, 1), lip.lightened(0.35))
			draw_rect(Rect2(x, p.y + 9, 16, 2), Color(0, 0, 0, 0.3))
			draw_rect(Rect2(x, p.y + 11, 16, 1), Color(0, 0, 0, 0.12))
	# soft shadows under props and hiding places
	for p in W.props:
		var w := 22.0 if p.k == "tree" else 14.0
		_shadow(Vector2(p.x, lv.gyc(p.col)), w)
	for s in W.spots: _shadow(Vector2(s.x, lv.gyc(s.col)), 16.0)
	_shadow(Vector2(lv.tent_x(), lv.gy(lv.tent_x())), 30.0)

func _shadow(p: Vector2, w: float) -> void:
	for k in 3:
		var ww := w * (1.0 - k * 0.25)
		draw_rect(Rect2(p.x - ww * 0.5, p.y - 1.0, ww, 2.0), Color(0, 0, 0, 0.09))
