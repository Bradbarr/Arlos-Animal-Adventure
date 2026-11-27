extends Node2D
## Living details along the ground, redrawn each frame for the part on screen:
## grass blades that sway in the breeze and bend away as the ranger walks through,
## little flowers, glinting snow and shells on the sand.
var lv
var _kind := "grass"
var _blade: Color
var _tip: Color
var _flowers := false

const FLOWER_COLS := ["#ff8fb8", "#ffe27a", "#ffffff", "#b49cff", "#ff9a5a"]

static func _r(a: int, b: int) -> float:
	return fmod(absf(sin(a * 12.9898 + b * 78.233) * 43758.5453), 1.0)

func _ready() -> void:
	var top: String = lv.B.top
	match top:
		"snow": _kind = "snow"
		"sand", "redsand", "shingle": _kind = "sand"
		"volc": _kind = "volc"
		_: _kind = "grass"
	var img := Data.tile_side(lv.bid).get_image()
	var c := img.get_pixel(8, 2) if img else Color("#4bb043")
	_blade = c.darkened(0.05); _tip = c.lightened(0.25)
	if top == "dry": _blade = Color("#b89a4a"); _tip = Color("#e0c878")
	_flowers = top in ["grass", "leaf", "moss"] and not int(lv.B.get("night", 0)) == 1

func _draw() -> void:
	var W: Dictionary = lv.W
	var t: float = lv.t
	var P: Node2D = lv.P
	var c0: int = maxi(0, int((lv.cam_x - lv.view_w * 0.5) / 16.0) - 1)
	var c1: int = mini(W.N - 1, int((lv.cam_x + lv.view_w * 0.5) / 16.0) + 1)
	for c in range(c0, c1 + 1):
		if W.water[c] == 1: continue
		var y: float = lv.gyc(c)
		match _kind:
			"grass":
				for k in 5:
					var r := _r(c, k)
					var bx := c * 16.0 + 1.0 + k * 3.0 + roundf(r * 2.0)
					var bh := 2.0 + roundf(r * 3.0)
					var wind := sin(t * 1.6 + bx * 0.08) * 0.8 + sin(t * 3.1 + bx * 0.21) * 0.3
					var d := bx - P.position.x
					var push := 0.0
					if absf(d) < 12.0 and absf(P.position.y - y) < 6.0: push = signf(d) * (12.0 - absf(d)) * 0.25
					var lean := roundf(wind + push)
					draw_rect(Rect2(bx, y - bh + 1.0, 1, bh - 1.0), _blade)
					draw_rect(Rect2(bx + lean, y - bh, 1, 1), _tip)
					if _flowers and _r(c, k + 40) < 0.09:
						var fc := Color(FLOWER_COLS[int(_r(c, k + 50) * FLOWER_COLS.size()) % FLOWER_COLS.size()])
						var fy := y - bh - 2.0
						draw_rect(Rect2(bx + lean - 1, fy, 3, 1), fc); draw_rect(Rect2(bx + lean, fy - 1, 1, 3), fc)
						draw_rect(Rect2(bx + lean, fy, 1, 1), Color("#ffe27a") if fc != Color("#ffe27a") else Color("#ff9a5a"))
			"snow":
				for k in 3:
					var gx := c * 16.0 + roundf(_r(c, k) * 15.0)
					var tw := sin(t * 2.0 + gx * 0.7 + k)
					if tw > 0.92: draw_rect(Rect2(gx, y + 1.0 + k, 1, 1), Color(1, 1, 1, 0.95))
			"sand":
				if _r(c, 9) < 0.12:
					var sx := c * 16.0 + 4.0 + roundf(_r(c, 10) * 8.0)
					draw_rect(Rect2(sx, y + 1, 3, 2), Color("#fff0e0")); draw_rect(Rect2(sx + 1, y + 1, 1, 1), Color("#ffb8a0"))
				var tw := sin(t * 1.5 + c * 1.3)
				if tw > 0.96: draw_rect(Rect2(c * 16.0 + 8.0, y + 2.0, 1, 1), Color(1, 1, 1, 0.9))
			"volc":
				if _r(c, 11) < 0.2:
					var gl := 0.5 + 0.5 * sin(t * 2.0 + c)
					draw_rect(Rect2(c * 16.0 + 5.0, y + 3.0, 2, 1), Color(1.0, 0.45, 0.15, 0.4 + gl * 0.5))
