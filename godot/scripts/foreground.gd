extends Node2D
## Soft, dark plants that drift past in front of everything at the very bottom of the screen.
## They move faster than the world, which gives a gentle sense of depth.
var lv
var _col: Color

func _ready() -> void:
	_col = Color(lv.B.far[1]).darkened(0.62)
	_col.a = 0.8

func _draw() -> void:
	var vs := get_viewport_rect().size
	var cam: Camera2D = lv.cam
	var left: float = cam.position.x - vs.x * 0.5
	var bottom: float = cam.position.y + vs.y * 0.5
	var sp := 1.35
	var gap := 150.0
	var t: float = lv.t
	var i := floorf((lv.cam_x * sp - 60.0) / gap)
	while true:
		var sx: float = i * gap - lv.cam_x * sp
		if sx > vs.x + 40.0: break
		var x := left + sx
		var r := fmod(absf(sin(i * 91.7) * 43758.5453), 1.0)
		if r < 0.55 and sx > -60.0:
			# a soft clump of broad leaves, swaying slowly
			var n := 4 + int(r * 5.0)
			for k in n:
				var bh := 14.0 + fmod(k * 7.3 + r * 13.0, 16.0)
				var bx := x + k * 5.0 - n * 2.5
				var lean := sin(t * 0.9 + k * 0.7 + i) * 2.0 + (k - n * 0.5) * 1.6
				var tip := Vector2(bx + lean, bottom - bh)
				var mid := Vector2(bx + lean * 0.5, bottom - bh * 0.55)
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 3, bottom + 1), mid + Vector2(-3, 0), tip, mid + Vector2(3, 0), Vector2(bx + 3, bottom + 1)]), _col)
		i += 1.0
