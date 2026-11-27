extends Node2D
## Streams and lagoons. Drawn in front of the ranger so wading looks right.
## Deeper water is darker, the surface catches the sky, and light ripples across it.
var lv
var _top: Color
var _deep: Color

func _ready() -> void:
	var sky := Color(lv.B.sky[0])
	_top = Color(0.3, 0.68, 0.95).lerp(sky, 0.25); _top.a = 0.5
	_deep = Color(0.08, 0.3, 0.55).lerp(sky.darkened(0.5), 0.2); _deep.a = 0.72

func _draw() -> void:
	var W: Dictionary = lv.W
	var t: float = lv.t
	var c0: int = maxi(0, int((lv.cam_x - lv.view_w * 0.5) / 16) - 1)
	var c1: int = mini(W.N - 1, int((lv.cam_x + lv.view_w * 0.5) / 16) + 1)
	for c in range(c0, c1 + 1):
		if W.water[c] == 0: continue
		var fl: int = WorldGen.GB + W.h[c] * 16
		var sy: int = fl - 13
		for x in range(0, 16, 2):
			var wx := c * 16 + x
			var w := roundf(sin(t * 2.0 + wx * 0.18) * 1.0 + sin(t * 1.3 - wx * 0.07) * 0.6)
			var top := sy + w
			var depth := fl - top
			for k in 4:
				var y0 := top + depth * k / 4.0
				draw_rect(Rect2(wx, y0, 2, depth / 4.0 + 1.0), _top.lerp(_deep, k / 3.0))
			draw_rect(Rect2(wx, top, 2, 1), Color(0.9, 0.98, 1.0, 0.8))
			if sin(t * 3.0 + wx * 0.5) > 0.85: draw_rect(Rect2(wx, top + 2, 2, 1), Color(1, 1, 1, 0.55))
			# light ripples on the bed
			if sin(t * 1.7 + wx * 0.3) * sin(t * 1.1 - wx * 0.21) > 0.45: draw_rect(Rect2(wx, fl - 2, 2, 1), Color(0.8, 0.95, 1.0, 0.3))
		# foam where the water meets the bank
		if c > 0 and W.water[c - 1] == 0: draw_rect(Rect2(c * 16, sy - 1, 3, 2), Color(1, 1, 1, 0.6 + 0.3 * sin(t * 4.0)))
		if c < W.N - 1 and W.water[c + 1] == 0: draw_rect(Rect2(c * 16 + 13, sy - 1, 3, 2), Color(1, 1, 1, 0.6 + 0.3 * sin(t * 4.0 + 1.0)))
