extends Node2D
## The backdrop, drawn in screen space behind the world:
## a smooth sky, a glowing sun (or moon and stars), soft light rays, puffy clouds,
## distant mountains, two rolling hill layers with tree silhouettes, haze between layers
## and the odd flock of birds. Everything slides at its own speed for depth.
var lv

var _shape := "round"
var _cold := false
var _night := false
var _haze: Color
var _cols: Array = []          # layer colours, far to near
var _birds_t := 8.0
var _birds_x := -40.0
var _birds_y := 40.0

const SHAPES := {"pine": "pine", "snowpine": "pine", "palm": "palm", "gum": "round", "acacia": "flat", "baobab": "flat",
	"cactus": "cactus", "dead": "dead", "seastack": "stack", "willow": "willow", "mangrove": "willow"}

func _ready() -> void:
	var B: Dictionary = lv.B
	_shape = SHAPES.get(B.trees[0], "round")
	_cold = B.top == "snow" or B.name == "Arctic"
	_night = int(B.get("night", 0)) == 1
	var bot := Color(B.sky[1])
	_haze = bot
	var f0 := Color(B.far[0]); var f1 := Color(B.far[1])
	_cols = [f1.lerp(_haze, 0.55), f0.lerp(_haze, 0.35), f0.lerp(f1, 0.4).darkened(0.08)]

static func _ss(x: float) -> float: return x * x * (3.0 - 2.0 * x)

func _draw() -> void:
	var vs := get_viewport_rect().size
	var B: Dictionary = lv.B
	var t: float = lv.t
	var cx: float = lv.cam_x
	var top := Color(B.sky[0]); var bot := Color(B.sky[1])
	var gl: float = lv.ground_line()
	# --- smooth sky gradient with a bright band near the horizon
	var y := 0
	while y < int(gl) + 4:
		var k := clampf(y / gl, 0.0, 1.0)
		var c := top.lerp(bot, _ss(k))
		if not _night: c = c.lerp(bot.lightened(0.35), pow(k, 6.0) * 0.6)
		draw_rect(Rect2(0, y, vs.x, 2), c)
		y += 2
	draw_rect(Rect2(0, gl, vs.x, vs.y), bot)
	var sun := Vector2(roundf(vs.x * 0.76), 30)
	# --- sun or moon, stars
	if _night:
		for k in 70:
			var sx := fmod(k * 97.31 + 13.0, vs.x); var sy := fmod(k * 53.7, maxf(20.0, gl - 30.0))
			var tw := 0.5 + 0.5 * sin(t * (1.0 + fmod(k * 0.37, 1.5)) + k)
			var sz := 2.0 if k % 11 == 0 else 1.0
			draw_rect(Rect2(sx, sy, sz, sz), Color(1, 1, 1, 0.35 + tw * 0.6))
		for r in [26.0, 18.0, 12.0]: draw_circle(sun, r, Color(0.75, 0.85, 1.0, 0.06))
		draw_circle(sun, 8, Color("#f2f5ff")); draw_circle(sun + Vector2(3, -2), 7, Color(top.r, top.g, top.b, 1.0))
		# a slow shooting star now and then
		var ph := fmod(t, 11.0)
		if ph < 0.8:
			var p0 := Vector2(vs.x * 0.15 + ph * 120.0, 18 + ph * 30.0)
			for i in 8: draw_rect(Rect2(p0.x - i * 3, p0.y - i * 0.75, 2, 1), Color(1, 1, 1, 0.7 - i * 0.08))
	else:
		var glow := Color(1.0, 0.93, 0.7)
		for r in [46.0, 34.0, 24.0, 16.0]: draw_circle(sun, r, Color(glow.r, glow.g, glow.b, 0.07))
		draw_circle(sun, 10, Color("#fff3b0")); draw_circle(sun, 7, Color("#fffbe6"))
		# soft light rays fanning down from the sun
		for i in 6:
			var a := 1.75 + (i - 2.5) * 0.22 + sin(t * 0.15 + i * 1.7) * 0.05
			var w := 0.035 + 0.02 * sin(t * 0.3 + i)
			var L := gl * 1.3
			draw_colored_polygon(PackedVector2Array([sun, sun + Vector2(cos(a - w), sin(a - w)) * L, sun + Vector2(cos(a + w), sin(a + w)) * L]),
				Color(1, 0.97, 0.85, 0.045))
	# --- clouds in three depths
	for d in 3:
		var sp: float = [0.02, 0.05, 0.09][d]
		var n: int = [3, 3, 2][d]
		var sc: float = [0.6, 0.85, 1.15][d]
		var a: float = float([0.55, 0.75, 0.95][d]) * (0.35 if _night else 1.0)
		for k in n:
			var span := vs.x + 120.0
			var x := fmod(fmod(k * 173.0 + d * 61.0 + t * (2.0 + d * 1.5) - cx * sp, span) + span, span) - 60.0
			var yy := 12.0 + fmod(k * 29.0 + d * 17.0, 40.0) + d * 6.0
			_cloud(Vector2(x, yy), sc, a, bot)
	# --- distant birds
	if not _night:
		_birds_t -= get_process_delta_time()
		if _birds_t < 0.0:
			_birds_x += get_process_delta_time() * 14.0
			for i in 4:
				var bx := _birds_x - i * 9.0 - (i % 2) * 3.0; var by := _birds_y + (i % 2) * 5.0 + i
				var flap := 1.0 if int(t * 5.0 + i) % 2 == 0 else 0.0
				draw_rect(Rect2(bx - 2, by - flap, 2, 1), Color(0.2, 0.22, 0.28, 0.6)); draw_rect(Rect2(bx + 1, by - flap, 2, 1), Color(0.2, 0.22, 0.28, 0.6))
				draw_rect(Rect2(bx, by, 1, 1), Color(0.2, 0.22, 0.28, 0.6))
			if _birds_x > vs.x + 60.0: _birds_x = -40.0; _birds_y = 24.0 + randf() * 30.0; _birds_t = 14.0 + randf() * 10.0
	# --- far mountains
	var base := gl + 2.0
	var mcol: Color = _cols[0]
	var x0 := 0
	while x0 < int(vs.x) + 2:
		var wx := x0 + cx * 0.06
		var h := 52.0 + 22.0 * (1.0 - absf(sin(wx * 0.011))) + 10.0 * (1.0 - absf(sin(wx * 0.029 + 1.3))) + 4.0 * sin(wx * 0.09)
		var h2 := 52.0 + 22.0 * (1.0 - absf(sin((wx + 2.0) * 0.011))) + 10.0 * (1.0 - absf(sin((wx + 2.0) * 0.029 + 1.3))) + 4.0 * sin((wx + 2.0) * 0.09)
		var lit := h2 < h  # slope facing the sun
		draw_rect(Rect2(x0, base - h, 2, h + 2), mcol.lightened(0.06) if lit else mcol)
		if h > 66.0:
			var cap := (h - 66.0) * 0.6 + 1.0
			var cc := Color("#f4f8ff") if _cold else mcol.lightened(0.22)
			cc.a = 1.0 if _cold else 0.6
			draw_rect(Rect2(x0, base - h, 2, cap), cc if lit else cc.darkened(0.12))
		x0 += 2
	_fog(vs, base - 26.0, 30.0, 0.35)
	# --- two hill layers with tree silhouettes
	for layer in 2:
		var col: Color = _cols[1 + layer]
		var sp := 0.16 if layer == 0 else 0.3
		var amp := 13.0 if layer == 0 else 10.0
		var hb := 30.0 if layer == 0 else 18.0
		x0 = 0
		while x0 < int(vs.x) + 4:
			var wx := x0 + cx * sp
			var h := hb + sin(wx * 0.013 + layer * 2.0) * amp + sin(wx * 0.037 + layer) * 4.0
			draw_rect(Rect2(x0, base - h, 2, h + 2), col)
			draw_rect(Rect2(x0, base - h, 2, 1), col.lightened(0.1))
			x0 += 2
		# trees along the ridge, spaced in world space so they slide smoothly
		var gap := 26.0 if layer == 0 else 34.0
		var off := cx * sp
		var first := floorf((off - 20.0) / gap)
		var i := first
		while i * gap - off < vs.x + 20.0:
			var r := fmod(absf(sin(i * 12.9898 + layer * 78.233) * 43758.5453), 1.0)
			if r > 0.35:
				var tx := roundf(i * gap - off + r * 10.0)
				var wx := tx + off
				var th := hb + sin(wx * 0.013 + layer * 2.0) * amp + sin(wx * 0.037 + layer) * 4.0
				_tree(Vector2(tx, base - th + 1.0), (0.55 if layer == 0 else 0.8) * (0.8 + r * 0.4), col.darkened(0.06 + layer * 0.04), t)
			i += 1.0
		if layer == 0: _fog(vs, base - 14.0, 18.0, 0.25)

func _fog(vs: Vector2, y: float, h: float, a: float) -> void:
	var c := _haze
	for k in int(h / 2.0):
		c.a = a * (float(k) / (h / 2.0))
		draw_rect(Rect2(0, y + k * 2.0, vs.x, 2), c)

func _cloud(p: Vector2, s: float, a: float, tint: Color) -> void:
	var white := Color(1, 1, 1).lerp(tint, 0.12); white.a = a
	var shade := Color(1, 1, 1).lerp(tint, 0.45).darkened(0.05); shade.a = a
	var blobs := [[0, 0, 7], [8, -4, 9], [18, -1, 8], [26, 2, 6], [-7, 3, 5]]
	for b in blobs: draw_circle(p + Vector2(b[0], b[1] + 2.0) * s, b[2] * s, shade)
	for b in blobs: draw_circle(p + Vector2(b[0], b[1] - 0.5) * s, b[2] * s * 0.92, white)
	var hi := Color(1, 1, 1, a)
	draw_circle(p + Vector2(7, -6) * s, 4.0 * s, hi)

func _tree(p: Vector2, s: float, c: Color, t: float) -> void:
	var sway := sin(t * 0.8 + p.x * 0.05) * 0.6
	match _shape:
		"pine":
			for k in 4:
				var w := (3.0 + k * 2.0) * s; var yy := p.y - (16.0 - k * 4.0) * s
				draw_rect(Rect2(p.x - w + sway * (3 - k) * 0.3, yy, w * 2.0, 4.0 * s + 1.0), c)
			if _cold: draw_rect(Rect2(p.x - 2.0 * s, p.y - 17.0 * s, 4.0 * s, 2.0), Color(0.95, 0.97, 1.0, 0.8))
			draw_rect(Rect2(p.x - 1, p.y, 2, 3), c)
		"palm":
			for k in 6: draw_rect(Rect2(p.x + k * 0.6 * s, p.y - k * 3.0 * s, 2, 4), c)
			var tp := Vector2(p.x + 3.6 * s + sway, p.y - 18.0 * s)
			for d in [-1.0, 1.0]:
				for k in 5: draw_rect(Rect2(tp.x + d * k * 2.0 * s, tp.y + k * k * 0.25 * s, 2.0 * s + 1.0, 2), c)
		"flat":
			draw_rect(Rect2(p.x - 1, p.y - 10.0 * s, 2, 10.0 * s), c)
			draw_rect(Rect2(p.x - 9.0 * s + sway, p.y - 13.0 * s, 18.0 * s, 4.0 * s), c)
			draw_rect(Rect2(p.x - 6.0 * s + sway, p.y - 15.0 * s, 12.0 * s, 2.0 * s), c)
		"cactus":
			draw_rect(Rect2(p.x - 1.5 * s, p.y - 12.0 * s, 3.0 * s + 1.0, 12.0 * s), c)
			draw_rect(Rect2(p.x - 5.0 * s, p.y - 8.0 * s, 2.0 * s + 1.0, 5.0 * s), c); draw_rect(Rect2(p.x - 5.0 * s, p.y - 4.0 * s, 4.0 * s, 2), c)
			draw_rect(Rect2(p.x + 3.0 * s, p.y - 10.0 * s, 2.0 * s + 1.0, 4.0 * s), c); draw_rect(Rect2(p.x + 1.0 * s, p.y - 6.0 * s, 4.0 * s, 2), c)
		"dead":
			draw_rect(Rect2(p.x - 1, p.y - 14.0 * s, 2, 14.0 * s), c)
			draw_rect(Rect2(p.x - 6.0 * s, p.y - 10.0 * s, 6.0 * s, 1), c); draw_rect(Rect2(p.x, p.y - 7.0 * s, 6.0 * s, 1), c)
		"stack":
			draw_rect(Rect2(p.x - 4.0 * s, p.y - 18.0 * s, 8.0 * s, 18.0 * s), c)
			draw_rect(Rect2(p.x - 3.0 * s, p.y - 21.0 * s, 5.0 * s, 3.0 * s), c)
		"willow":
			draw_rect(Rect2(p.x - 1, p.y - 8.0 * s, 2, 8.0 * s), c)
			draw_circle(Vector2(p.x + sway, p.y - 13.0 * s), 7.0 * s, c)
			for k in 5: draw_rect(Rect2(p.x - 7.0 * s + k * 3.5 * s + sway, p.y - 13.0 * s, 1.0 + s, 10.0 * s), c)
		_:
			draw_rect(Rect2(p.x - 1, p.y - 7.0 * s, 2, 7.0 * s), c)
			draw_circle(Vector2(p.x + sway, p.y - 12.0 * s), 6.0 * s, c)
			draw_circle(Vector2(p.x - 4.0 * s + sway, p.y - 9.0 * s), 4.5 * s, c)
			draw_circle(Vector2(p.x + 4.0 * s + sway, p.y - 9.0 * s), 4.5 * s, c)
