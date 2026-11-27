class_name Sanct
extends Node2D
## The Animal Sanctuary: a round island to explore. Gather wood, dig blocks, build fenced homes,
## and when a home has everything its animal needs, the animal moves in.

signal finished(res: String)

const TS := 16
const NN := SD.N
const ZL := ["meadow", "mountain", "snow", "volcano", "desert", "savanna", "marsh", "jungle", "wildwood", "beach", "sea"]
const DIRS := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]
const GROW_SECS := 90.0
const MEAL_SECS := 240.0
const PORTIONS := 5

var gnd := PackedByteArray()
var obj := PackedByteArray()
var zmask := PackedByteArray()
var bmask := PackedByteArray()
var Z: Dictionary = {}
var meta := {}                 # tile -> food in a bowl
var port := {}                 # tile -> meals left in a bowl
var habs: Array = []
var animals: Array = []
var regrow: Array = []
var fx: Array = []
var pops: Array = []
var amb: Array = []

var pos := Vector2.ZERO
var dir := 0
var wk := 0.0
var use_t := 0.0
var hold_t := 0.0
var auto_tgt = null
var pending = null
var stuck := 0.0
var step_t := 0.0
var t := 0.0
var tool := 0
var item := ""
var fence_a = null
var drag_on := false
var fish = null
var chop = null
var busy := false
var cur_hab = null
var zone := ""
var eval_t := 0.0
var save_t := 0.0
var scan_t := 0.0
var hut_cd := 0.0
var cheer_t := 0.0
var _tex_dirty := false
var ground_img: Image
var ground_tex: ImageTexture
var cam: Camera2D
var ui: SUI
var _post: ShaderMaterial
var _lights: Node2D
var _fire_cd := 0.0

static func setup_input() -> void:
	var map := {
		"s_left": [Data._key(KEY_LEFT), Data._key(KEY_A), Data._btn(JOY_BUTTON_DPAD_LEFT), Data._axis(JOY_AXIS_LEFT_X, -1.0)],
		"s_right": [Data._key(KEY_RIGHT), Data._key(KEY_D), Data._btn(JOY_BUTTON_DPAD_RIGHT), Data._axis(JOY_AXIS_LEFT_X, 1.0)],
		"s_up": [Data._key(KEY_UP), Data._key(KEY_W), Data._btn(JOY_BUTTON_DPAD_UP), Data._axis(JOY_AXIS_LEFT_Y, -1.0)],
		"s_down": [Data._key(KEY_DOWN), Data._key(KEY_S), Data._btn(JOY_BUTTON_DPAD_DOWN), Data._axis(JOY_AXIS_LEFT_Y, 1.0)],
		"s_use": [Data._key(KEY_SPACE), Data._key(KEY_ENTER), Data._key(KEY_E), Data._key(KEY_Z), Data._btn(JOY_BUTTON_A)],
		"s_next": [Data._key(KEY_R), Data._btn(JOY_BUTTON_RIGHT_SHOULDER)],
		"s_prev": [Data._key(KEY_Q), Data._btn(JOY_BUTTON_LEFT_SHOULDER)],
		"s_bag": [Data._key(KEY_B), Data._key(KEY_I), Data._btn(JOY_BUTTON_Y)],
		"s_goals": [Data._key(KEY_G), Data._btn(JOY_BUTTON_X)],
		"s_map": [Data._key(KEY_M), Data._btn(JOY_BUTTON_BACK)],
	}
	for a in map:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.4)
			for e in map[a]: InputMap.action_add_event(a, e)

func _ready() -> void:
	setup_input()
	SD.data()
	_load_or_make()
	_build_masks()
	_build_ground()
	cam = Camera2D.new(); cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = NN * TS; cam.limit_bottom = NN * TS
	cam.position = pos; add_child(cam); cam.make_current()
	_make_post()
	ui = SUI.new(); ui.s = self; add_child(ui)
	for h in habs:
		h.ck = null
		if h.arrived: _spawn_animal(h)
	eval_all(true)
	for i in 14: _spawn_ambient(true)
	Sfx.music("music_sanct"); Sfx.ambience("amb_quiet")
	ui.refresh()

# ---------------------------------------------------------------- saving
func _load_or_make() -> void:
	var sv = Data.save.get("sanct")
	if sv is Dictionary and str(sv.get("gnd", "")) != "":
		Z = sv
		gnd = Marshalls.base64_to_raw(str(Z.gnd)); obj = Marshalls.base64_to_raw(str(Z.obj))
	if gnd.size() != NN * NN:
		var w := SGen.make(randi())
		gnd = w.gnd; obj = w.obj
		Z = {"inv": {"wood": 14, "fence": 36, "gate": 2, "sign": 3, "bowl": 3}, "water": 0, "habs": [], "meta": {}, "port": {}, "time": 40.0,
			"tool": 0, "item": "", "px": SD.BX * TS + 8.0, "py": (SD.BY + 1.0) * TS + 8.0, "told": {}, "zones": {}}
		Data.save["sanct"] = Z
	meta = {}; port = {}
	for k in Z.get("meta", {}): meta[int(k)] = str(Z.meta[k])
	for k in Z.get("port", {}): port[int(k)] = int(Z.port[k])
	habs = (Z.get("habs", []) as Array).duplicate(true)
	for h in habs:
		h.x = int(h.x); h.y = int(h.y); h.age = float(h.get("age", 0.0)); h.hung = float(h.get("hung", 0.0))
		h.arrived = bool(h.get("arrived", false)); h.grown = bool(h.get("grown", false)); h.fedOnce = bool(h.get("fedOnce", false))
	Z.habs = []
	pos = Vector2(float(Z.get("px", 648.0)), float(Z.get("py", 700.0)))
	tool = int(Z.get("tool", 0)); item = str(Z.get("item", ""))
	if not Z.has("inv"): Z.inv = {}
	for k in Z.inv: Z.inv[k] = int(Z.inv[k])
	Z.time = float(Z.get("time", 40.0)); Z.water = int(Z.get("water", 0))
	if not Z.has("told"): Z.told = {}
	if not Z.has("zones"): Z.zones = {}
	# anything chopped last time has grown back
	var stump := SD.o("stump"); var tree := SD.o("tree")
	for i in NN * NN:
		if int(obj[i]) == stump: obj[i] = tree

func save() -> void:
	if gnd.is_empty(): return
	Z.gnd = Marshalls.raw_to_base64(gnd); Z.obj = Marshalls.raw_to_base64(obj)
	Z.px = int(pos.x); Z.py = int(pos.y); Z.tool = tool; Z.item = item
	var m := {}; for k in meta: m[str(k)] = meta[k]
	var p := {}; for k in port: p[str(k)] = port[k]
	Z.meta = m; Z.port = p
	var hs: Array = []
	for h in habs:
		hs.append({"an": h.an, "x": h.x, "y": h.y, "arrived": h.arrived, "grown": h.grown, "age": h.age, "hung": h.hung, "fedOnce": h.fedOnce})
	Z.habs = hs
	Data.save["sanct"] = Z
	Data.write_save()

# ---------------------------------------------------------------- ground
func _build_masks() -> void:
	zmask.resize(NN * NN); bmask.resize(NN * NN)
	for y in NN:
		for x in NN:
			zmask[y * NN + x] = ZL.find(SD.zone_at(x, y))
			bmask[y * NN + x] = 1 if SD.in_build(x, y) else 0

func _build_ground() -> void:
	ground_img = Image.create(NN * TS, NN * TS, false, Image.FORMAT_RGBA8)
	for y in NN:
		for x in NN: _paint(x, y)
	ground_tex = ImageTexture.create_from_image(ground_img)

func _g(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= NN or y >= NN: return SD.G_WATER
	return int(gnd[y * NN + x])

func _depth(x: int, y: int) -> int:
	var best := 3
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if _g(x + dx, y + dy) != SD.G_WATER and _g(x + dx, y + dy) != SD.G_PIT:
				best = mini(best, maxi(absi(dx), absi(dy)))
	return clampi(best - 1, 0, 2)

func _blend_edge(x: int, y: int, d: Vector2i, target: Color, amounts: Array) -> void:
	for k in amounts.size():
		for p in 16:
			var px := x * TS; var py := y * TS
			if d.x != 0: px += (k if d.x < 0 else 15 - k); py += p
			else: py += (k if d.y < 0 else 15 - k); px += p
			var c := ground_img.get_pixel(px, py)
			ground_img.set_pixel(px, py, c.lerp(target, float(amounts[k])))

func _paint(x: int, y: int) -> void:
	var g := _g(x, y)
	var depth := _depth(x, y) if g == SD.G_WATER else clampi(int(SD.vnoise(x, y, 5.0, 2) * 3.0 + SD.hash2(x, y, 9) * 0.5), 0, 2)
	var v := int(SD.hash2(x, y, 7) * 4.0)
	ground_img.blit_rect(SArt.floor_img(g, v, depth), Rect2i(0, 0, 16, 16), Vector2i(x * TS, y * TS))
	if g == SD.G_PIT: return
	for d in DIRS:
		var g2 := _g(x + d.x, y + d.y)
		if g2 == g or g2 == SD.G_PIT: continue
		if g == SD.G_WATER:
			_blend_edge(x, y, d, Color("#f4ffff"), [0.4, 0.18])
		elif g2 == SD.G_WATER:
			_blend_edge(x, y, d, Color(0.1, 0.18, 0.22), [0.32, 0.16])
		else:
			_blend_edge(x, y, d, SArt.tile_color(g2), [0.5, 0.3, 0.12])

func _repaint(x: int, y: int) -> void:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var nx := x + dx; var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < NN and ny < NN: _paint(nx, ny)
	_tex_dirty = true

func set_ground(x: int, y: int, g: int) -> void:
	gnd[y * NN + x] = g
	_repaint(x, y)

func _make_post() -> void:
	var pl := CanvasLayer.new(); pl.layer = 5; add_child(pl)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new(); _post.shader = load("res://shaders/post.gdshader"); r.material = _post; pl.add_child(r)
	_post.set_shader_parameter("vignette", 0.28)
	_post.set_shader_parameter("sun_col", Vector4(1.0, 0.95, 0.75, 0.0))
	var ll := CanvasLayer.new(); ll.layer = 6; ll.follow_viewport_enabled = true; add_child(ll)
	_lights = Node2D.new(); var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _lights.material = cm
	ll.add_child(_lights); _lights.draw.connect(_draw_lights)

# ---------------------------------------------------------------- time
func night() -> float:
	var tm: float = Z.time
	return 0.0 if tm < 150.0 else (tm - 150.0) / 20.0 if tm < 170.0 else 1.0 if tm < 220.0 else 1.0 - (tm - 220.0) / 20.0

func _update_light() -> void:
	var tm: float = Z.time
	var nt := night()
	var warm := clampf(1.0 - absf(tm - 160.0) / 28.0, 0.0, 1.0)
	var dawn := clampf(1.0 - absf(tm - 232.0) / 18.0, 0.0, 1.0)
	var tint := Vector3(1.0, 1.0, 1.0) + Vector3(0.05, -0.02, -0.12) * warm + Vector3(0.04, -0.03, 0.02) * dawn
	var m := maxf(tint.x, maxf(tint.y, tint.z))
	tint = (tint / m * 1.02).lerp(Vector3(0.5, 0.58, 0.85), nt * 0.85)
	_post.set_shader_parameter("tint", tint)
	_post.set_shader_parameter("night", nt * 0.8)
	var vs := get_viewport_rect().size
	var sp := get_viewport().get_canvas_transform() * (pos - Vector2(0, 10))
	_post.set_shader_parameter("lamp", Vector2(sp.x / vs.x, sp.y / vs.y))
	_post.set_shader_parameter("aspect", vs.x / vs.y)

# ---------------------------------------------------------------- helpers
func inb(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < NN and y < NN
func oname(i: int) -> String: return SD.ONAMES[int(obj[i])]
func tile_of(p: Vector2) -> Vector2i: return Vector2i(floori(p.x / TS), floori((p.y - 2.0) / TS))
func zone_of(x: int, y: int) -> String: return ZL[int(zmask[y * NN + x])]
func in_b(x: int, y: int) -> bool: return inb(x, y) and bmask[y * NN + x] == 1
func inv(k: String) -> int: return int(Z.inv.get(k, 0))

func can_stand(p: Vector2) -> bool:
	for off in [Vector2(-4, -5), Vector2(4, -5), Vector2(-4, 0), Vector2(4, 0)]:
		var tx := floori((p.x + off.x) / TS); var ty := floori((p.y + off.y) / TS)
		if not inb(tx, ty): return false
		var i := ty * NN + tx
		if SD.is_solid(int(obj[i])) or int(gnd[i]) == SD.G_WATER: return false
	return true

func target_tile() -> Vector2i:
	return tile_of(pos) + (DIRS[dir] as Vector2i)

func animal_at(tx: int, ty: int):
	for A in animals:
		if A.get("sleep", -1) == -1 and tile_of(A.pos) == Vector2i(tx, ty): return A
	return null

func fence_stock() -> int: return inv("fence") + inv("wood") * 2

func add_fx(p: Vector2, v: Vector2, life: float, c: Color, g: float = 0.0, s: float = 1.0) -> void:
	fx.append({"p": p, "v": v, "l": life, "l0": life, "c": c, "g": g, "s": s})

func burst(p: Vector2, cols: Array, n: int, sp: float = 40.0, up: float = 20.0, life: float = 0.6) -> void:
	for i in n:
		var a := randf() * TAU
		add_fx(p, Vector2(cos(a), sin(a)) * sp * randf() + Vector2(0, -up), life * (0.6 + randf() * 0.6), cols[randi() % cols.size()], 90.0, 1.0 + float(randi() % 2))

func pop(p: Vector2, tex: Texture2D, n: String = "", life: float = 1.1) -> void:
	pops.append({"p": p, "tex": tex, "n": n, "life": life, "l0": life})

func deny(tx: int, ty: int, ic: String = "cross") -> void:
	Sfx.play("nope", 1.0, 0.7)
	pop(Vector2(tx * TS + 8, ty * TS - 2), Icons.tex("cross") if ic == "cross" else SArt.item_icon(ic), "", 0.9)

func gain(k: String, n: int, tx: int, ty: int) -> void:
	Z.inv[k] = inv(k) + n
	pop(Vector2(tx * TS + 8, ty * TS - 2), SArt.item_icon(k), "+%d" % n, 1.2)
	Sfx.play("pop", 0.9 + randf() * 0.25, 0.9)
	ui.refresh()

# ---------------------------------------------------------------- the main loop
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	Z.time = fmod(float(Z.time) + dt, 240.0)
	if not busy:
		_move_player(dt)
		_use_input(dt)
	use_t = maxf(0.0, use_t - dt); hut_cd = maxf(0.0, hut_cd - dt); cheer_t = maxf(0.0, cheer_t - dt)
	_update_fishing(dt)
	_update_world(dt)
	cam.position = cam.position.lerp(pos - Vector2(0, 8), 1.0 - exp(-7.0 * dt))
	_update_light()
	if _tex_dirty: ground_tex.update(ground_img); _tex_dirty = false
	queue_redraw(); _lights.queue_redraw()

func _move_player(dt: float) -> void:
	var v := Input.get_vector("s_left", "s_right", "s_up", "s_down")
	if v == Vector2.ZERO and auto_tgt != null:
		var d: Vector2 = auto_tgt - pos
		if d.length() < 3.0: auto_tgt = null
		else:
			v = Vector2(signf(d.x) if absf(d.x) > 2.0 else 0.0, signf(d.y) if absf(d.y) > 2.0 else 0.0)
			if v.x != 0.0 and v.y != 0.0: v = v.normalized()
	elif v != Vector2.ZERO: auto_tgt = null; pending = null
	if pending != null and auto_tgt == null:
		var pt: Vector2i = pending
		pending = null
		if maxi(absi(pt.x - tile_of(pos).x), absi(pt.y - tile_of(pos).y)) <= 2: _face_and_act(pt)
	if pending != null:
		var pt2: Vector2i = pending
		if maxi(absi(pt2.x - tile_of(pos).x), absi(pt2.y - tile_of(pos).y)) <= 1:
			auto_tgt = null; pending = null; _face_and_act(pt2); return
	if v == Vector2.ZERO:
		wk = 0.0; return
	if absf(v.x) >= absf(v.y): dir = 3 if v.x > 0.0 else 2
	else: dir = 0 if v.y > 0.0 else 1
	fish = null
	var sp := 70.0 * dt * minf(v.length(), 1.0)
	var old := pos
	if v.x != 0.0 and can_stand(pos + Vector2(v.x * sp, 0)): pos.x += v.x * sp
	if v.y != 0.0 and can_stand(pos + Vector2(0, v.y * sp)): pos.y += v.y * sp
	wk += dt
	if pos.is_equal_approx(old):
		stuck += dt
		if stuck > 0.35: auto_tgt = null; stuck = 0.0
	else:
		stuck = 0.0
		step_t -= dt
		if step_t <= 0.0: step_t = 0.28; Sfx.play("step", 0.9 + randf() * 0.3, 0.5)

func _use_input(dt: float) -> void:
	if Input.is_action_just_pressed("s_use"): hold_t = 0.0; _act_ahead()
	elif Input.is_action_pressed("s_use"):
		hold_t += dt
		if hold_t > 0.4 and tool != 4: _act_ahead()
	if Input.is_action_just_pressed("s_next"): set_tool((tool + 1) % SD.TOOLS.size() if item != "" or (tool + 1) % SD.TOOLS.size() != 5 else 0)
	if Input.is_action_just_pressed("s_prev"): set_tool(_prev_tool())
	if Input.is_action_just_pressed("s_bag"): ui.open_bag()
	if Input.is_action_just_pressed("s_goals"): ui.open_goals()
	if Input.is_action_just_pressed("s_map"): ui.open_map()
	for k in 5:
		if Input.is_key_pressed(KEY_1 + k) and not _keys_down.get(k, false): set_tool(k)
		_keys_down[k] = Input.is_key_pressed(KEY_1 + k)

var _keys_down := {}

func _prev_tool() -> int:
	var k := (tool + SD.TOOLS.size() - 1) % SD.TOOLS.size()
	if k == 5 and item == "": k = 4
	return k

func _act_ahead() -> void:
	var tt := target_tile()
	act(tt.x, tt.y)

func _face_and_act(tt: Vector2i) -> void:
	var me := tile_of(pos)
	var dx := tt.x - me.x; var dy := tt.y - me.y
	if dx != 0 or dy != 0: dir = (2 if dx < 0 else 3) if absi(dx) >= absi(dy) else (1 if dy < 0 else 0)
	act(tt.x, tt.y)

func set_tool(i: int) -> void:
	if i == 5 and item == "":
		ui.open_bag(); return
	tool = i; fence_a = null; fish = null; chop = null
	Sfx.play("click")
	ui.refresh()

func hold(k: String) -> void:
	if k == "wood": Sfx.play("nope"); return
	if k == "fence": tool = 4; item = ""; fence_a = null
	else: item = k; tool = 5
	Sfx.play("click"); ui.refresh()

# ---------------------------------------------------------------- tapping and clicking
func _unhandled_input(e: InputEvent) -> void:
	if busy: return
	if e.is_action_pressed("pause"): ui.open_pause(); get_viewport().set_input_as_handled(); return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var w: Vector2 = get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			if ui.touch_hit(e.position): return
			_tap(w)
		else: _tap_up(w)
	elif e is InputEventMouseMotion and drag_on:
		pass

func _tap(w: Vector2) -> void:
	var tx := floori(w.x / TS); var ty := floori(w.y / TS)
	if not inb(tx, ty): return
	if tool == 4:
		if fence_a == null: fence_a = Vector2i(tx, ty); drag_on = true; Sfx.play("click")
		else: fence_tap(tx, ty); drag_on = false
		return
	var me := tile_of(pos)
	var A = null
	for q in animals:
		if q.get("sleep", -1) == -1 and absf(q.pos.x - w.x) < 12.0 and w.y > q.pos.y - 26.0 and w.y < q.pos.y + 4.0: A = q
	if A != null and (A.pos - pos).length() < 48.0 and tool != 5: pet(A); return
	if maxi(absi(tx - me.x), absi(ty - me.y)) <= 2 and not (tx == me.x and ty == me.y):
		auto_tgt = null; pending = null; _face_and_act(Vector2i(tx, ty))
	else:
		auto_tgt = Vector2(tx * TS + 8, ty * TS + 12); stuck = 0.0
		var o := int(obj[ty * NN + tx])
		pending = Vector2i(tx, ty) if (o != 0 or int(gnd[ty * NN + tx]) == SD.G_WATER) else null

func _tap_up(w: Vector2) -> void:
	if not drag_on or fence_a == null: return
	drag_on = false
	var tx := floori(w.x / TS); var ty := floori(w.y / TS)
	if Vector2i(tx, ty) != fence_a: fence_tap(tx, ty)

# ---------------------------------------------------------------- using tools
func _needs_tool(on: String) -> String:
	match on:
		"tree", "palm", "birch": return "axe"
		"boulder", "reeds": return "shovel"
	return ""

func act(tx: int, ty: int) -> void:
	if use_t > 0.0 or not inb(tx, ty): return
	use_t = 0.3
	var i := ty * NN + tx
	var on := oname(i)
	var gg := int(gnd[i])
	var tname: String = SD.TOOLS[tool]
	var inm := in_b(tx, ty)
	var wp := Vector2(tx * TS + 8, ty * TS + 8)
	var z := zone_of(tx, ty)
	var A = animal_at(tx, ty)
	if A != null and tname != "item": pet(A); return
	if fish != null: fish = null
	if tname == "hands":
		var nt := _needs_tool(on)
		if nt != "": tool = SD.TOOLS.find(nt); tname = nt; ui.refresh(); pop(wp + Vector2(0, -12), SArt.icon(nt), "", 0.8)
	if on == "sign" and tname != "axe" and tname != "item":
		var h = hab_at_sign(tx, ty)
		if h != null: ui.open_pen(h)
		return
	if (SD.is_den(int(obj[i])) and tname == "hands"):
		for B in animals:
			if B.get("sleep", -1) == i: _peek(B); return
	match tname:
		"hands": _hands(tx, ty, i, on, gg, inm, wp, z)
		"axe": _axe(tx, ty, i, on, inm, wp)
		"shovel": _shovel(tx, ty, i, on, gg, inm, wp)
		"bucket": _bucket(tx, ty, i, on, gg, inm, wp)
		"fence": fence_tap(tx, ty)
		"item": _place(tx, ty, i, on, gg, inm, wp, z, A)

func _natural(i: int, o: int, secs: float) -> void:
	regrow.append({"i": i, "o": o, "t": secs})

func _hands(tx: int, ty: int, i: int, on: String, gg: int, inm: bool, wp: Vector2, z: String) -> void:
	match on:
		"hut":
			if hut_cd > 0.0: deny(tx, ty, "meat"); return
			hut_cd = 5.0; gain("meat", 1, tx, ty); burst(wp, [Color.WHITE, Color("#ffe27a")], 6); Sfx.play("sparkle", 1.0, 0.6)
		"fruit": gain("fruit", 2, tx, ty); burst(wp + Vector2(0, -10), [Color("#e5342b"), Color("#ffe27a")], 5)
		"pine": gain("nuts", 1, tx, ty)
		"hazel": gain("nuts", 2, tx, ty)
		"heather":
			gain("nectar", 1, tx, ty)
			if not inm: obj[i] = 0; _natural(i, SD.o("heather"), 25.0)
		"mush", "shells":
			obj[i] = 0; gain("mushroom" if on == "mush" else "shells", 1, tx, ty)
			if not inm or z == "beach": _natural(i, SD.o(on), 30.0)
		"bush": gain("greens", 2, tx, ty); burst(wp, [Color("#4bb043"), Color("#8fd060")], 5)
		"oldlog": gain("bugs", 2, tx, ty)
		"tall":
			gain("seeds", 2, tx, ty); obj[i] = 0
			if not inm: _natural(i, SD.o("tall"), 20.0)
		"flower":
			gain("flower", 1, tx, ty); obj[i] = 0
			if not inm: _natural(i, SD.o("flower"), 30.0)
		"lily": obj[i] = 0; gain("lily", 1, tx, ty); Sfx.play("splash", 1.0, 0.5)
		"bowl", "bowlf", "trough", "troughf":
			pop(wp + Vector2(0, -12), SArt.icon("bag"), "", 0.8)
		"cactus": deny(tx, ty)
		"none", "stump", "sap", "sapf", "sapp", "ball":
			if gg == SD.G_WATER and on == "none": _start_fishing(tx, ty, z)
			elif gg == SD.G_PIT: deny(tx, ty, "bucketfull")
			elif on == "none": pass
		_:
			pass

func _start_fishing(tx: int, ty: int, z: String) -> void:
	var me := tile_of(pos)
	if maxi(absi(tx - me.x), absi(ty - me.y)) > 2: return
	fish = {"t": 1.8 + randf() * 1.4, "x": tx, "y": ty, "z": z}
	Sfx.play("splash", 1.1, 0.5)
	pop(Vector2(tx * TS + 8, ty * TS), SArt.item_icon("fish"), "", 0.7)

func _update_fishing(dt: float) -> void:
	if fish == null: return
	fish.t -= dt
	if fish.t <= 0.0:
		var f: Dictionary = fish
		fish = null
		var q := randf()
		var n := 1 if q < 0.6 else (2 if q < 0.9 else 3)
		var k := "shrimp" if str(f.z) == "marsh" else "fish"
		gain(k, n, int(f.x), int(f.y)); Sfx.play("splash", 1.0, 0.7)
		burst(Vector2(int(f.x) * TS + 8, int(f.y) * TS + 8), [Color("#bfe6ff"), Color.WHITE], 10, 50.0)

func _axe(tx: int, ty: int, i: int, on: String, inm: bool, wp: Vector2) -> void:
	var o := int(obj[i])
	if on in ["tree", "fruit", "palm", "pine", "birch"]:
		if chop == null or int(chop.i) != i: chop = {"i": i, "n": 0}
		chop.n += 1
		Sfx.play("chop", 0.9 + randf() * 0.2)
		burst(wp + Vector2(0, -8), [Color("#c89a5a"), Color("#7a4f2a"), Color("#4bb043")], 6, 40.0)
		if int(chop.n) >= 3:
			chop = null
			gain("wood", 6, tx, ty)
			var sp := "sapling" if (on == "tree" or on == "birch") else ("fruitsap" if on == "fruit" else ("palmsap" if on == "palm" else ""))
			if sp != "": Z.inv[sp] = inv(sp) + 1
			if inm: obj[i] = 0
			else: obj[i] = SD.o("stump"); _natural(i, o, 40.0)
			burst(wp + Vector2(0, -12), [Color("#4bb043"), Color("#35862f"), Color("#8fd060")], 16, 70.0, 40.0, 0.9)
		return
	const BUILT := ["fence", "gate", "sign", "trough", "troughf", "bowl", "bowlf", "shelter", "logpile", "lantern", "bench", "flag", "ball", "cave", "sett", "nestbox", "bughotel", "rockpool"]
	if on in BUILT:
		for B in animals:
			if B.get("sleep", -1) == i: deny(tx, ty, "zzz"); return
		var key: String = {"troughf": "trough", "bowlf": "bowl"}.get(on, on)
		if on == "sign":
			var h = hab_at_sign(tx, ty)
			if h != null:
				animals = animals.filter(func(q): return q.h != h)
				habs.erase(h)
		meta.erase(i); port.erase(i)
		obj[i] = 0; gain(key, 1, tx, ty); Sfx.play("chop", 1.2, 0.7)
		eval_t = 0.0
		return
	if on == "cactus": deny(tx, ty)
	elif on in ["boulder", "reeds"]: pop(wp + Vector2(0, -12), SArt.icon("shovel"), "", 0.8)
	elif on != "none": deny(tx, ty, "axe")

const DIG := {"bush": "bush", "reeds": "reeds", "boulder": "boulder", "flower": "flower", "sap": "sapling", "sapf": "fruitsap", "sapp": "palmsap",
	"mush": "mushroom", "shells": "shells", "heather": "heather", "hazel": "bush", "tall": "tallgrass"}
const FLOORKEY := {0: "b_grass", 1: "b_dry", 2: "b_snow", 3: "b_sand", 4: "b_mud", 5: "b_rock", 6: "b_volc", 7: "b_moss", 11: "b_leaf", 12: "b_heath", 14: "b_redsand"}

func _shovel(tx: int, ty: int, i: int, on: String, gg: int, inm: bool, wp: Vector2) -> void:
	if DIG.has(on):
		var o := int(obj[i]); obj[i] = 0
		gain(str(DIG[on]), 1, tx, ty); Sfx.play("dig")
		burst(wp, [Color("#8a5a33"), Color("#6fbb48")], 8)
		if not inm: _natural(i, o, 35.0)
		return
	if on != "none" and on != "stump":
		if on in ["tree", "fruit", "palm", "pine", "birch"]: pop(wp + Vector2(0, -12), SArt.icon("axe"), "", 0.8)
		else: deny(tx, ty, "axe")
		return
	if gg == SD.G_WATER: pop(wp + Vector2(0, -8), SArt.icon("bucket"), "", 0.8); return
	if gg == SD.G_PIT: pop(wp + Vector2(0, -8), SArt.icon("bucketfull"), "", 0.8); return
	if not FLOORKEY.has(gg): return
	Sfx.play("dig")
	burst(wp, [Color("#8a5a33"), Color("#75492a"), Color("#9a683c")], 10, 50.0)
	gain(str(FLOORKEY[gg]), 1, tx, ty)
	if inm:
		if on == "stump": obj[i] = 0
		set_ground(tx, ty, SD.G_PIT); _flood(tx, ty)

func _flood(x: int, y: int) -> void:
	for d in DIRS:
		if _g(x + d.x, y + d.y) == SD.G_WATER:
			set_ground(x, y, SD.G_WATER); Sfx.play("splash", 1.0, 0.6)
			burst(Vector2(x * TS + 8, y * TS + 8), [Color("#bfe6ff"), Color.WHITE], 8)
			_flood_from(x, y); return

func _flood_from(x: int, y: int) -> void:
	var st: Array = [Vector2i(x, y)]
	while not st.is_empty():
		var c: Vector2i = st.pop_back()
		for d in DIRS:
			var nx: int = c.x + d.x; var ny: int = c.y + d.y
			if in_b(nx, ny) and int(gnd[ny * NN + nx]) == SD.G_PIT:
				set_ground(nx, ny, SD.G_WATER); st.append(Vector2i(nx, ny))

func _bucket(tx: int, ty: int, i: int, on: String, gg: int, inm: bool, wp: Vector2) -> void:
	if gg == SD.G_WATER and (on == "none" or on == "lily"):
		Z.water = 5; Sfx.play("splash"); burst(wp, [Color("#bfe6ff"), Color.WHITE], 8)
		pop(wp + Vector2(0, -8), SArt.icon("bucketfull"), "", 0.9); ui.refresh()
	elif on == "trough":
		if int(Z.water) > 0: Z.water -= 1; obj[i] = SD.o("troughf"); Sfx.play("splash"); ui.refresh(); eval_t = 0.0
		else: deny(tx, ty, "bucket")
	elif gg == SD.G_PIT:
		if int(Z.water) > 0:
			Z.water -= 1; set_ground(tx, ty, SD.G_WATER); Sfx.play("splash"); burst(wp, [Color("#bfe6ff"), Color.WHITE], 10)
			_flood_from(tx, ty); ui.refresh(); eval_t = 0.0
		else: deny(tx, ty, "bucket")
	else:
		pop(wp + Vector2(0, -8), SArt.icon("shovel") if int(Z.water) > 0 else SArt.icon("bucket"), "", 0.8)

func _place(tx: int, ty: int, i: int, on: String, gg: int, inm: bool, wp: Vector2, z: String, A) -> void:
	var k := item
	if k == "" or inv(k) <= 0: item = ""; tool = 0; ui.refresh(); return
	var I: Dictionary = SD.data().items[k]
	var ok := false
	if bool(I.food):
		if on == "bowl" or on == "bowlf":
			obj[i] = SD.o("bowlf"); meta[i] = k; port[i] = PORTIONS; ok = true; Sfx.play("pop")
			pop(wp + Vector2(0, -10), SArt.item_icon(k), "", 1.0)
			var h = hab_at(tx, ty)
			if h != null: h.hung = 0.0
		elif A != null: pet(A); ok = true
		else: deny(tx, ty, "bowl")
	elif bool(I.water):
		if gg != SD.G_WATER or on != "none" or not inm: deny(tx, ty)
		else: obj[i] = SD.o(str(I.o)); ok = true; Sfx.play("splash")
	elif not inm:
		deny(tx, ty, "room")
	elif I.g != null:
		var gid := int(SD.GNAMES[str(I.g)])
		if (on != "none" and on != "tall" and on != "flower") or gg == SD.G_WATER: deny(tx, ty)
		elif gg == gid: deny(tx, ty)
		else:
			if on != "none": obj[i] = 0
			set_ground(tx, ty, gid); ok = true; Sfx.play("place")
			burst(wp, [Color.WHITE, SArt.tile_color(gid)], 5, 30.0)
	elif I.o != null:
		var me := tile_of(pos)
		if on != "none": deny(tx, ty)
		elif gg == SD.G_WATER or gg == SD.G_PIT: deny(tx, ty)
		elif me == Vector2i(tx, ty): deny(tx, ty, "room")
		elif animal_at(tx, ty) != null: deny(tx, ty)
		else:
			obj[i] = SD.o(str(I.o)); ok = true; Sfx.play("place")
			burst(wp, [Color("#c79a5a"), Color.WHITE], 5, 30.0)
			if k == "sign":
				Z.inv[k] = inv(k) - 1
				ui.refresh()
				ui.open_picker(tx, ty)
				if inv(k) <= 0: item = ""; tool = 0
				ui.refresh()
				return
	if ok:
		Z.inv[k] = inv(k) - 1
		if inv(k) <= 0: item = ""; tool = 0
		eval_t = 0.0
		ui.refresh()

func craft(k: String) -> bool:
	var R = SD.recipe(k)
	if R == null: return false
	for m in R.need: if inv(str(m)) < int(R.need[m]): Sfx.play("nope"); return false
	for m in R.need: Z.inv[str(m)] = inv(str(m)) - int(R.need[m])
	Z.inv[k] = inv(k) + int(R.gives)
	Sfx.play("place"); ui.refresh(); return true

# ---------------------------------------------------------------- building a pen
## 0 = a fence can go here, 1 = something solid is already here and works as part of the wall, 2 = can't build here
func fence_class(x: int, y: int) -> int:
	if not in_b(x, y): return 2
	var i := y * NN + x
	var o := oname(i)
	if int(gnd[i]) == SD.G_WATER or int(gnd[i]) == SD.G_PIT: return 2
	if o == "fence" or o == "gate": return 1
	if o in ["none", "tall", "flower", "stump", "shells", "sap", "sapf", "sapp", "lily", "ball", "mush", "heather"]:
		return 2 if animal_at(x, y) != null else 0
	if SD.is_solid(int(obj[i])): return 1
	return 2

func _fence_ok(x: int, y: int) -> bool:
	return fence_class(x, y) == 0

## If a fence went up right where the ranger is standing, step out of it.
func _unstick() -> void:
	if can_stand(pos): return
	for r in range(1, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := pos + Vector2(dx * TS, dy * TS)
				if can_stand(c): pos = c; return

func pen_rect(a: Vector2i, b: Vector2i) -> Rect2i:
	return Rect2i(mini(a.x, b.x), mini(a.y, b.y), absi(a.x - b.x) + 1, absi(a.y - b.y) + 1)

func pen_tiles(r: Rect2i) -> Array:
	var out: Array = []
	for x in range(r.position.x, r.end.x):
		out.append(Vector2i(x, r.position.y)); out.append(Vector2i(x, r.end.y - 1))
	for y in range(r.position.y + 1, r.end.y - 1):
		out.append(Vector2i(r.position.x, y)); out.append(Vector2i(r.end.x - 1, y))
	return out

func pen_gate(r: Rect2i) -> Vector2i:
	var best := Vector2i(r.position.x + r.size.x / 2, r.end.y - 1)
	if fence_class(best.x, best.y) == 0: return best
	var bd := 9999.0
	for c in pen_tiles(r):
		if fence_class(c.x, c.y) != 0: continue
		var d: float = Vector2(c - best).length()
		if d < bd: bd = d; best = c
	return best

func fence_tap(tx: int, ty: int) -> void:
	if fence_a == null: fence_a = Vector2i(tx, ty); Sfx.play("click"); return
	var a: Vector2i = fence_a
	fence_a = null
	var wp := Vector2(tx * TS + 8, ty * TS + 8)
	if a == Vector2i(tx, ty):
		# a single tap on a fence takes it back up
		var i := ty * NN + tx
		if oname(i) == "fence" or oname(i) == "gate":
			obj[i] = 0; Z.inv.fence = inv("fence") + 1; Sfx.play("chop", 1.2, 0.6); eval_t = 0.0; ui.refresh()
		return
	var r := pen_rect(a, Vector2i(tx, ty))
	if r.size.x < 3 or r.size.y < 3 or r.size.x > 22 or r.size.y > 22:
		deny(tx, ty, "room"); return
	var tiles := pen_tiles(r)
	var gate_t := pen_gate(r)
	var cost := 0
	for c in tiles:
		var fc := fence_class(c.x, c.y)
		if fc == 2:
			deny(c.x, c.y); return
		if fc == 0 and c != gate_t: cost += 1
	if fence_stock() < cost:
		Sfx.play("nope"); pop(wp + Vector2(0, -10), SArt.item_icon("fence"), "%d" % cost, 1.2); return
	var use_wood := maxi(0, cost - inv("fence"))
	if use_wood > 0:
		var w := (use_wood + 1) / 2
		Z.inv.wood = inv("wood") - w; Z.inv.fence = inv("fence") + w * 2
	Z.inv.fence = inv("fence") - cost
	for c in tiles:
		var i2: int = c.y * NN + c.x
		if fence_class(c.x, c.y) != 0: continue
		if c == gate_t:
			if inv("gate") > 0: Z.inv.gate = inv("gate") - 1
			obj[i2] = SD.o("gate")
		else: obj[i2] = SD.o("fence")
		burst(Vector2(c.x * TS + 8, c.y * TS + 8), [Color("#c79a5a"), Color.WHITE], 3, 25.0)
	Sfx.play("place"); Sfx.play("gate", 1.0, 0.5)
	_unstick()
	eval_t = 0.0; ui.refresh()

# ---------------------------------------------------------------- homes
func hab_at_sign(tx: int, ty: int):
	for h in habs:
		if h.x == tx and h.y == ty: return h
	return null

func hab_at(tx: int, ty: int):
	var i := ty * NN + tx
	for h in habs:
		if h.get("cells") != null and h.cells.has(i): return h
	return null

func hab_for(an: String):
	for h in habs:
		if h.an == an: return h
	return null

func create_hab(an: String, tx: int, ty: int) -> Dictionary:
	var h := {"an": an, "x": tx, "y": ty, "arrived": false, "grown": false, "age": 0.0, "hung": 0.0, "fedOnce": false, "ck": null}
	habs.append(h)
	eval_hab(h); save()
	return h

func cancel_sign(tx: int, ty: int) -> void:
	obj[ty * NN + tx] = 0; Z.inv.sign = inv("sign") + 1; ui.refresh()

func _gname(g: int) -> String:
	for k in SD.GNAMES: if int(SD.GNAMES[k]) == g: return str(k)
	return "grass"

func eval_hab(h: Dictionary) -> Dictionary:
	var J := SD.data()
	var A: Dictionary = J.an[h.an]
	var seen := {}
	var st: Array = [Vector2i(h.x, h.y)]
	seen[h.y * NN + h.x] = true
	var cnt_g := {}; var cnt_o := {}
	var water := 0; var troughs := 0
	var closed := true; var gate := false; var bowl := -1; var fed := false
	var cap := 1400 if (str(A.size) == "giant" or str(A.size) == "large") else 420
	var t_rockpool := SD.o("rockpool"); var t_troughf := SD.o("troughf"); var t_bowl := SD.o("bowl"); var t_bowlf := SD.o("bowlf")
	var t_gate := SD.o("gate"); var t_fence := SD.o("fence")
	while not st.is_empty():
		var c: Vector2i = st.pop_back()
		var i := c.y * NN + c.x
		var o := int(obj[i]); var gg := int(gnd[i])
		if gg == SD.G_WATER or o == t_rockpool: water += 1
		else: cnt_g[gg] = int(cnt_g.get(gg, 0)) + 1
		cnt_o[o] = int(cnt_o.get(o, 0)) + 1
		if o == t_troughf: troughs += 1
		if o == t_bowl and bowl < 0: bowl = i
		if o == t_bowlf:
			if str(meta.get(i, "")) == str(A.food): fed = true; bowl = i
			elif bowl < 0: bowl = i
		if SD.is_solid(o) and not (c.x == h.x and c.y == h.y): continue    # trees, bowls and so on are walls: count them, don't flow through
		for d in DIRS:
			var nx: int = c.x + d.x; var ny: int = c.y + d.y
			if not in_b(nx, ny): closed = false; continue
			var ni := ny * NN + nx
			var no := int(obj[ni])
			if no == t_gate: gate = true; continue
			if no == t_fence: continue
			if not seen.has(ni): seen[ni] = true; st.append(Vector2i(nx, ny))
		if seen.size() > cap: closed = false; break
	var ch := int(A.ch)
	var room: int = int(J.room.get(str(A.size), 12)) if ch > 1 else 12
	var list: Array = []
	list.append({"ic": "pen", "have": 0, "need": 0, "ok": closed and gate, "tip": "Close every gap in the fence, and add a gate." if not closed else "Add a gate to the fence.", "kind": "pen"})
	list.append({"ic": "room", "have": seen.size() if closed else 0, "need": room, "ok": closed and seen.size() >= room, "tip": "Make the pen bigger. Animals need room to roam.", "kind": "room"})
	for q in J.reqs[h.an]:
		var kind := str(q.k)
		if kind == "g":
			var gid := int(SD.GNAMES[str(q.g)])
			var v := int(cnt_g.get(gid, 0)) if closed else 0
			list.append({"ic": "b_" + str(q.g), "have": v, "need": int(q.n), "ok": v >= int(q.n), "tip": "Dig %s blocks (%s), then place them inside." % [str(q.g).replace("volc", "volcanic").replace("redsand", "red sand"), _where(str(q.g))], "kind": "g"})
		elif kind == "o":
			var v2 := 0
			if closed:
				for nm in q.o: v2 += int(cnt_o.get(SD.o(str(nm)), 0))
			list.append({"ic": str(q.o[0]), "have": v2, "need": int(q.n), "ok": v2 >= int(q.n), "tip": "%s: put %d inside the pen." % [str(q.l), int(q.n)], "kind": "o"})
		elif kind == "w":
			var v3 := water if closed else 0
			list.append({"ic": "drop", "have": v3, "need": int(q.n), "ok": v3 >= int(q.n), "tip": "Dig holes with the shovel, then pour water in with the bucket.", "kind": "w"})
		elif kind == "t":
			list.append({"ic": "troughf", "have": 0, "need": 0, "ok": closed and troughs > 0, "tip": "Make a trough, place it, and fill it with the bucket.", "kind": "t"})
		elif kind == "f":
			var fk := str(q.f)
			list.append({"ic": fk, "have": 0, "need": 0, "ok": closed and (fed or (bool(h.arrived) and bowl >= 0)), "tip": "Put %s in a food bowl inside the pen." % str(J.foods[fk]).to_lower(), "kind": "f"})
	h.cells = seen; h.closed = closed and gate
	var decor := 0
	for nm in SD.DECOR_NAMES: decor += int(cnt_o.get(SD.o(nm), 0))
	var liked := 0
	for nm in J.likes.get(h.an, []): liked += mini(2, int(cnt_o.get(SD.o(str(nm)), 0)))
	var bio := "meadow"; var bn := 0
	for k in cnt_g:
		if int(cnt_g[k]) > bn and J.biomeof.has(_gname(int(k))): bn = int(cnt_g[k]); bio = str(J.biomeof[_gname(int(k))])
	if water > bn and closed: bio = "wetland"
	var home := str(A.home)
	var bio_ok := bio == home or (home == "wetland" and bio == "sea") or (home == "sea" and water > 0)
	var happy := mini(10, decor + liked * 2 + (2 if fed else 0) + (2 if bio_ok else 0)) if closed else 0
	var all := true
	for q in list: if not bool(q.ok): all = false
	h.ck = {"list": list, "all": all, "fed": fed, "bowl": bowl, "size": seen.size(), "decor": decor, "bio": bio, "bio_ok": bio_ok, "happy": happy}
	if fed: h.fedOnce = true
	return h.ck

func _where(g: String) -> String:
	return {"moss": "jungle", "snow": "snow", "sand": "desert", "dry": "savanna", "mud": "marsh", "rock": "mountains", "volc": "volcano", "leaf": "wild wood", "heath": "wild wood", "redsand": "desert", "grass": "meadow"}.get(g, "island")

func eval_all(quiet: bool = false) -> void:
	for h in habs:
		var ck := eval_hab(h)
		if bool(ck.all) and not bool(h.arrived):
			h.arrived = true; h.age = 0.0; h.hung = 0.0
			_spawn_animal(h)
			var an: String = h.an
			if not quiet:
				Sfx.play("found"); get_tree().create_timer(0.5).timeout.connect(func(): Sfx.play("cry"))
				burst(Vector2(h.x * TS + 8, h.y * TS), [Color("#ffe27a"), Color.WHITE, Color("#ff8ab0"), Color("#8fd060")], 28, 80.0, 50.0, 1.1)
				var nm: String = Data.animals[an].baby
				Data.speak("The %s has a new home!" % nm)
				pop(Vector2(h.x * TS + 8, h.y * TS - 14), Icons.tex("heart"), "", 2.0)
				cheer_t = 1.4
				eval_hab(h)
				save()

func _spawn_animal(h: Dictionary) -> void:
	for A in animals: if A.h == h: return
	animals.append({"an": h.an, "h": h, "pos": Vector2(h.x * TS + 8, h.y * TS + 22), "tgt": null, "wait": 1.0, "face": 1, "wk": 0.0, "hop": 0.0, "sleep": -1})

func _walkable(A: Dictionary, tx: int, ty: int) -> bool:
	var i := ty * NN + tx
	if A.h.get("cells") == null or not A.h.cells.has(i): return false
	if SD.is_solid(int(obj[i])): return false
	var gg := int(gnd[i])
	if gg == SD.G_PIT: return false
	if str(A.an) == "starfish": return gg == SD.G_WATER or int(obj[i]) == SD.o("rockpool")
	if gg == SD.G_WATER and not (str(A.an) in SD.data().swim): return false
	return true

func _nap_time() -> bool: return float(Z.time) > 50.0 and float(Z.time) < 130.0

func _update_animal(A: Dictionary, dt: float) -> void:
	var J := SD.data()
	A.hop = maxf(0.0, float(A.hop) - dt)
	if bool(J.an[A.an].noct) and bool(A.h.closed):
		if _nap_time() and int(A.sleep) == -1 and A.tgt == null and float(A.wait) <= 0.2 and A.h.get("cells") != null:
			for c in A.h.cells:
				if SD.is_den(int(obj[c])):
					var taken := false
					for q in animals: if q != A and int(q.sleep) == int(c): taken = true
					if not taken: A.sleep = c; A.pos = Vector2((int(c) % NN) * TS + 8, (int(c) / NN) * TS + 12); break
		elif not _nap_time() and int(A.sleep) != -1: A.sleep = -1; A.wait = 0.0
		if int(A.sleep) != -1:
			if not SD.is_den(int(obj[int(A.sleep)])): A.sleep = -1
			else: return
	var me := tile_of(A.pos)
	if A.tgt == null:
		A.wk = 0.0; A.wait = float(A.wait) - dt
		if float(A.wait) <= 0.0:
			if not bool(A.h.closed): A.wait = 1.0; return
			var opts: Array = []
			for d in DIRS: if _walkable(A, me.x + d.x, me.y + d.y): opts.append(d)
			if not opts.is_empty():
				var d2: Vector2i = opts[randi() % opts.size()]
				A.tgt = Vector2((me.x + d2.x) * TS + 8, (me.y + d2.y) * TS + 12)
				if d2.x != 0: A.face = d2.x
			elif not _walkable(A, me.x, me.y):
				for c in A.h.cells:
					if _walkable(A, int(c) % NN, int(c) / NN):
						A.pos = Vector2((int(c) % NN) * TS + 8, (int(c) / NN) * TS + 12); break
			A.wait = 0.6 + randf() * 2.5
	else:
		var d3: Vector2 = A.tgt - A.pos
		var dl := d3.length(); var sp := 16.0 * dt
		A.wk = float(A.wk) + dt
		if dl <= sp: A.pos = A.tgt; A.tgt = null
		else: A.pos += d3 / dl * sp

func pet(A: Dictionary) -> void:
	A.hop = 0.35; A.wait = 1.5
	Sfx.play("cry", 1.0 + randf() * 0.2, 0.55)
	pop(A.pos + Vector2(0, -26), Icons.tex("heart"), "", 1.2)
	burst(A.pos + Vector2(0, -12), [Color("#ff8ab0"), Color("#ffb0c4")], 5, 20.0, 20.0)
	var h: Dictionary = A.h
	if not bool(h.get("pet_said", false)):
		h.pet_said = true
		Data.speak(str(Data.animals[A.an].name))

func _peek(A: Dictionary) -> void:
	pop(A.pos + Vector2(0, -16), SArt.icon("zzz"), "", 1.3)

# ---------------------------------------------------------------- the world ticking along
func _update_world(dt: float) -> void:
	# things grow back
	for k in range(regrow.size() - 1, -1, -1):
		var g: Dictionary = regrow[k]
		g.t = float(g.t) - dt
		if float(g.t) <= 0.0:
			var oi := int(g.i)
			if int(obj[oi]) == 0 or oname(oi) == "stump": obj[oi] = int(g.o)
			regrow.remove_at(k)
	# saplings grow into trees
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = 3.0
		var sap := SD.o("sap"); var sapf := SD.o("sapf"); var sapp := SD.o("sapp")
		for i in NN * NN:
			var o := int(obj[i])
			if (o == sap or o == sapf or o == sapp) and randf() < 0.07 and tile_of(pos) != Vector2i(i % NN, i / NN):
				obj[i] = SD.o("tree") if o == sap else (SD.o("fruit") if o == sapf else SD.o("palm"))
				burst(Vector2((i % NN) * TS + 8, (i / NN) * TS + 4), [Color("#4bb043"), Color("#8fd060")], 8)
				Sfx.play("grow", 1.0, 0.5)
	# homes and animals
	eval_t -= dt
	if eval_t <= 0.0:
		eval_t = 0.6
		eval_all()
		_pick_current_hab()
	for h in habs:
		if not bool(h.arrived): continue
		var ck = h.get("ck")
		var fed: bool = ck != null and bool(ck.fed)
		if fed: h.fedOnce = true
		if bool(h.fedOnce) and not bool(h.grown):
			h.age = float(h.age) + dt
			if float(h.age) > GROW_SECS:
				h.grown = true; Sfx.play("grow"); Data.speak("The %s has grown up!" % str(Data.animals[h.an].baby))
				for A in animals: if A.h == h: burst(A.pos + Vector2(0, -8), [Color("#ffe27a"), Color.WHITE], 18, 60.0)
		if fed and ck != null and int(ck.bowl) >= 0:
			h.hung = float(h.hung) + dt
			if float(h.hung) > MEAL_SECS:
				h.hung = 0.0
				var bi := int(ck.bowl)
				port[bi] = int(port.get(bi, 1)) - 1
				if int(port[bi]) <= 0: obj[bi] = SD.o("bowl"); meta.erase(bi); port.erase(bi)
	for A in animals: _update_animal(A, dt)
	# zone
	var me := tile_of(pos)
	if inb(me.x, me.y):
		var z := zone_of(me.x, me.y)
		if z != zone:
			zone = z
			Sfx.ambience("amb_night" if night() > 0.5 and (z == "meadow" or z == "wildwood" or z == "savanna") else str(SD.ZONE_AMB[z]))
			if z != "sea" and float(Z.zones.get(z, -999.0)) < t - 90.0:
				Z.zones[z] = t
				ui.zone_toast(z)
	# particles and pops
	for k in range(fx.size() - 1, -1, -1):
		var p: Dictionary = fx[k]
		p.l = float(p.l) - dt
		if float(p.l) <= 0.0: fx.remove_at(k); continue
		p.v.y += float(p.g) * dt
		p.p += p.v * dt
	for k in range(pops.size() - 1, -1, -1):
		pops[k].life = float(pops[k].life) - dt
		pops[k].p.y -= dt * 14.0
		if float(pops[k].life) <= 0.0: pops.remove_at(k)
	_update_ambient(dt)
	save_t += dt
	if save_t > 10.0: save_t = 0.0; save()

func _pick_current_hab() -> void:
	var me := tile_of(pos)
	var best = null; var bd := 9.0
	for h in habs:
		var d := Vector2(h.x - me.x, h.y - me.y).length()
		var inside: bool = h.get("cells") != null and h.cells.has(me.y * NN + me.x)
		if inside: d = 0.0
		if d < bd: bd = d; best = h
	if best != cur_hab:
		cur_hab = best; ui.set_pen(cur_hab)
	elif cur_hab != null: ui.set_pen(cur_hab)

func _spawn_ambient(anywhere: bool = false) -> void:
	var vs := get_viewport_rect().size
	var c := cam.position if cam else pos
	var p := c + Vector2(randf_range(-vs.x * 0.6, vs.x * 0.6), randf_range(-vs.y * 0.6, vs.y * 0.6)) if anywhere or true else c
	var nt := night()
	if nt > 0.3 or (anywhere and randf() < 0.3):
		amb.append({"k": "fly", "p": p, "v": Vector2(randf_range(-6, 6), randf_range(-5, 5)), "l": 4.0 + randf() * 4.0, "l0": 6.0, "ph": randf() * 6.0})
	else:
		amb.append({"k": "petal", "p": p, "v": Vector2(randf_range(6, 14), randf_range(4, 9)), "l": 5.0 + randf() * 4.0, "l0": 8.0, "ph": randf() * 6.0, "c": [Color("#ffd6e8"), Color("#fff2b0"), Color.WHITE, Color("#b6f0a0")][randi() % 4]})

func _update_ambient(dt: float) -> void:
	if amb.size() < 16 and randf() < dt * 3.0: _spawn_ambient()
	var vs := get_viewport_rect().size
	for k in range(amb.size() - 1, -1, -1):
		var a: Dictionary = amb[k]
		a.l = float(a.l) - dt
		a.ph = float(a.ph) + dt
		a.p += a.v * dt
		if a.k == "fly": a.p.x += sin(float(a.ph) * 2.0) * 6.0 * dt; a.p.y += cos(float(a.ph) * 1.6) * 5.0 * dt
		else: a.p.y += sin(float(a.ph) * 2.4) * 8.0 * dt
		if float(a.l) <= 0.0 or (a.p - cam.position).length() > vs.length(): amb.remove_at(k)

# ---------------------------------------------------------------- drawing
func _view() -> Rect2:
	var vs := get_viewport_rect().size
	var c := cam.get_screen_center_position()
	return Rect2(c - vs * 0.5, vs)

func _draw() -> void:
	var v := _view()
	var x0 := clampi(floori(v.position.x / TS) - 1, 0, NN - 1)
	var y0 := clampi(floori(v.position.y / TS) - 1, 0, NN - 1)
	var x1 := clampi(ceili(v.end.x / TS) + 1, 0, NN - 1)
	var y1 := clampi(ceili(v.end.y / TS) + 1, 0, NN - 1)
	var src := Rect2(x0 * TS, y0 * TS, (x1 - x0 + 1) * TS, (y1 - y0 + 1) * TS)
	draw_texture_rect_region(ground_tex, src, src)
	# glints on the water, and a gentle foam line where it meets the shore
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if int(gnd[y * NN + x]) == SD.G_WATER:
				var ph := t * 1.4 + x * 0.9 + y * 1.7
				if sin(ph) > 0.55: draw_rect(Rect2(x * TS + 3 + int(fposmod(ph * 3.0, 8.0)), y * TS + 4 + (x * 5 + y * 3) % 8, 4, 1), Color(1, 1, 1, 0.38))
				var fa := 0.22 + 0.2 * sin(t * 1.8 + x * 0.6 + y * 0.9)
				for d in DIRS:
					var g2 := _g(x + d.x, y + d.y)
					if g2 == SD.G_WATER or g2 == SD.G_PIT: continue
					if d.x != 0: draw_rect(Rect2(x * TS + (2 if d.x < 0 else 13), y * TS + 1, 1, 14), Color(1, 1, 1, fa))
					else: draw_rect(Rect2(x * TS + 1, y * TS + (2 if d.y < 0 else 13), 14, 1), Color(1, 1, 1, fa))
	# build-area edge while building
	if tool >= 4:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if bmask[y * NN + x] == 0 and int(zmask[y * NN + x]) < 9: draw_rect(Rect2(x * TS, y * TS, TS, TS), Color(0.02, 0.05, 0.12, 0.2))
	# things standing up, row by row so nearer things cover farther ones
	var rows := {}
	var add := func(row: int, e: Dictionary) -> void:
		if not rows.has(row): rows[row] = []
		rows[row].append(e)
	add.call(tile_of(pos).y + (1 if false else 0), {"k": "player"})
	for A in animals:
		if int(A.sleep) == -1: add.call(floori(A.pos.y / TS), {"k": "animal", "a": A})
	for y in range(y0, mini(y1 + 5, NN - 1) + 1):
		for x in range(maxi(x0 - 3, 0), mini(x1 + 3, NN - 1) + 1):
			var o := int(obj[y * NN + x])
			if o != 0: _draw_obj(o, x, y)
		if rows.has(y):
			for e in rows[y]:
				if e.k == "player": _draw_player()
				else: _draw_animal(e.a)
	_draw_overlay()
	# slow cloud shadows drifting over the island in the daytime
	var day := 1.0 - night()
	if day > 0.1:
		var cs := SArt.soft(96, Color(0.05, 0.12, 0.2, 0.2), "cloud")
		for k in 7:
			var cxp := fposmod(k * 211.0 + t * (5.0 + k % 3), NN * TS + 200.0) - 100.0
			var cyp := 80.0 + k * 170.0 + sin(t * 0.07 + k) * 40.0
			var sz := Vector2(150 + (k % 3) * 40, 90 + (k % 2) * 30)
			if Rect2(cxp - sz.x / 2, cyp - sz.y / 2, sz.x, sz.y).intersects(v):
				draw_texture_rect(cs, Rect2(cxp - sz.x / 2, cyp - sz.y / 2, sz.x, sz.y), false, Color(1, 1, 1, day))

func _draw_obj(o: int, x: int, y: int) -> void:
	var on: String = SD.ONAMES[o]
	var px := x * TS; var py := y * TS
	var cx := float(px + 8); var by := float(py + 15)
	var zone_n: String = ZL[int(zmask[y * NN + x])]
	var v := (x * 7 + y * 13) % 2
	var sway := sin(t * 1.3 + x * 0.7 + y * 0.4) * 0.018
	var pname := ""
	var wob := 0.0
	match on:
		"tree": pname = "acacia" if zone_n == "savanna" else ("jungle" if zone_n == "jungle" else "oak"); wob = sway
		"fruit": pname = "apple"; wob = sway
		"palm": pname = "palm"; wob = sway * 1.4
		"pine": pname = "snowpine" if zone_n == "snow" or zone_n == "mountain" else "pine"; wob = sway * 0.8
		"birch": pname = "birch"; wob = sway
		"bush": pname = "bush"; wob = sway * 1.5
		"hazel": pname = "bramble"; wob = sway
		"reeds": pname = "reeds"; wob = sway * 2.0
		"boulder": pname = "lavarock" if zone_n == "volcano" else "boulder"
		"flower": pname = "flower"; wob = sway * 2.0
		"tall": pname = "tallgrass"; wob = sway * 2.5
		"oldlog": pname = "log"
		"cactus": pname = "cactus"
		"stump": pname = "stump"
		"mush": pname = "mushroom"
		"heather": pname = "heather"; wob = sway * 1.5
		"shells": pname = "shell"
		"seaweed": pname = "kelp"; wob = sway * 2.0
		"lily": pname = "lily"
		"sett": pname = "sett"
		"nestbox": pname = "birdhouse"
		"rockpool": pname = "tidepool"
		"hut": pname = "hut"
		"fire": pname = "campfire"; v = int(t * 7.0) % 2
	var solid_big := on in ["tree", "fruit", "palm", "pine", "birch", "hut", "bush", "hazel", "boulder", "cactus"]
	if solid_big: draw_texture(SArt.shadow(), Vector2(cx - 12, by - 6), Color(1, 1, 1, 0.9))
	if pname != "":
		var tex: AtlasTexture = Data.prop(pname, v)
		if tex != null:
			if wob != 0.0:
				draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(wob, 1), Vector2(cx, by)))
				draw_texture(tex, -Data.PROP_ORIGIN)
				draw_set_transform_matrix(Transform2D.IDENTITY)
			else: draw_texture(tex, Vector2(cx, by) - Data.PROP_ORIGIN)
		return
	var base := Vector2(px - SArt.OX, py - SArt.OY)
	match on:
		"fence":
			var m := 0
			if _is_fence(x, y - 1): m |= 1
			if _is_fence(x, y + 1): m |= 2
			if _is_fence(x - 1, y): m |= 4
			if _is_fence(x + 1, y): m |= 8
			draw_texture(SArt.fence(m), base)
		"gate": draw_texture(SArt.gate(_is_fence(x - 1, y) or _is_fence(x + 1, y)), base)
		"sign":
			draw_texture(Data.prop("sign", 0), Vector2(cx, by) - Data.PROP_ORIGIN)
			var h = hab_at_sign(x, y)
			if h != null:
				var bt := SArt.baby_small(h.an)
				draw_texture(bt, Vector2(cx - bt.get_width() / 2.0, by - 22 - bt.get_height() / 2.0))
		"bowlf":
			draw_texture(SArt.thing("bowl"), base)
			var f := str(meta.get(y * NN + x, ""))
			if f != "": draw_texture(SArt.item_icon(f), Vector2(cx - 5, by - 11))
		"sap", "sapf", "sapp", "trough", "troughf", "bowl", "shelter", "logpile", "bughotel", "lantern", "bench", "flag", "ball", "cave":
			draw_texture(SArt.thing(on), base)
			if on in ["trough", "troughf", "bowl", "shelter", "logpile", "cave", "bughotel"]: pass

func _is_fence(x: int, y: int) -> bool:
	if not inb(x, y): return false
	var o := int(obj[y * NN + x])
	return o == SD.o("fence") or o == SD.o("gate")

func _draw_player() -> void:
	var f := 0
	var flip := false
	var bob := 0.0
	var acting := use_t > 0.15
	if cheer_t > 0.0: f = 7 + int(t * 4.0) % 2
	elif acting: f = 9; flip = dir == 2
	elif dir == 0: f = 10; bob = absf(sin(wk * 10.0)) * -1.5 if wk > 0.0 else 0.0
	elif dir == 1: f = 11; bob = absf(sin(wk * 10.0)) * -1.5 if wk > 0.0 else 0.0
	else:
		f = 1 + int(wk * 9.0) % 4 if wk > 0.0 else 0
		flip = dir == 2
	draw_texture(SArt.shadow(), pos + Vector2(-12, -5))
	var tex := Data.ranger(f)
	if flip:
		draw_set_transform_matrix(Transform2D(Vector2(-1, 0), Vector2(0, 1), pos + Vector2(0, bob)))
		draw_texture(tex, -Data.RANGER_ORIGIN)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else: draw_texture(tex, pos + Vector2(0, bob) - Data.RANGER_ORIGIN)

func _draw_animal(A: Dictionary) -> void:
	var h: Dictionary = A.h
	var f := 0
	if A.tgt != null: f = 2 + int(float(A.wk) * 6.0) % 2
	elif fmod(t + float(hash(str(A.an)) % 7), 4.0) < 0.15: f = 1
	var hop := -sin(float(A.hop) / 0.35 * PI) * 5.0 if float(A.hop) > 0.0 else 0.0
	var tex := Data.animal(A.an, not bool(h.grown), f)
	draw_texture(SArt.shadow(), A.pos + Vector2(-12, -4), Color(1, 1, 1, 0.8))
	if int(A.face) < 0:
		draw_set_transform_matrix(Transform2D(Vector2(-1, 0), Vector2(0, 1), A.pos + Vector2(0, hop)))
		draw_texture(tex, -Data.ANIMAL_ORIGIN)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else: draw_texture(tex, A.pos + Vector2(0, hop) - Data.ANIMAL_ORIGIN)

func _draw_overlay() -> void:
	# sleeping animals
	for A in animals:
		if int(A.sleep) != -1:
			var p: Vector2 = A.pos + Vector2(4, -14 + sin(t * 2.0) * 1.5)
			draw_texture(SArt.icon("zzz"), p)
	# the tile you will use
	if not busy:
		var tt := target_tile()
		if fence_a != null: tt = _mouse_tile() if drag_on else target_tile()
		if inb(tt.x, tt.y):
			var a := 0.5 + 0.3 * sin(t * 6.0)
			var r := Rect2(tt.x * TS, tt.y * TS, TS, TS)
			var c := Color(1, 1, 1, a)
			for k in [[0, 0], [TS - 3, 0], [0, TS - 3], [TS - 3, TS - 3]]:
				draw_rect(Rect2(r.position + Vector2(k[0], k[1]), Vector2(3, 3)), c)
			var o := oname(tt.y * NN + tt.x)
			var nt := _needs_tool(o) if tool != SD.TOOLS.find(_needs_tool(o)) else ""
			if nt != "":
				var ic := SArt.icon(nt)
				draw_texture(ic, Vector2(tt.x * TS + 3, tt.y * TS - 12 + sin(t * 4.0) * 1.0), Color(1, 1, 1, 0.9))
	# the pen being drawn
	if tool == 4 and fence_a != null:
		var b := _mouse_tile() if drag_on else target_tile()
		var r2 := pen_rect(fence_a, b)
		var good := r2.size.x >= 3 and r2.size.y >= 3 and r2.size.x <= 22 and r2.size.y <= 22
		var gt := pen_gate(r2)
		for c in pen_tiles(r2):
			var fc := fence_class(c.x, c.y)
			if fc == 1: continue
			var col := Color(0.95, 0.8, 0.45, 0.55) if (fc == 0 and good) else Color(1, 0.3, 0.25, 0.55)
			if c == gt: col = Color(1, 0.85, 0.2, 0.75)
			draw_rect(Rect2(c.x * TS + 2, c.y * TS + 2, TS - 4, TS - 4), col)
	# fishing float
	if fish != null:
		var fp := Vector2(int(fish.x) * TS + 8, int(fish.y) * TS + 8 + sin(t * 5.0))
		draw_circle(fp, 2.0, Color("#e5342b")); draw_circle(fp + Vector2(0, -1), 1.0, Color.WHITE)
		for k in 2: draw_arc(fp, 4.0 + fposmod(t * 6.0 + k * 3.0, 6.0), 0, TAU, 14, Color(1, 1, 1, 0.5), 1.0)
	# floating things
	for a in amb:
		var al := clampf(minf(float(a.l), float(a.l0) - float(a.l) + 1.0) / 1.0, 0.0, 1.0)
		if a.k == "petal":
			var cc: Color = a.c; cc.a = al
			draw_rect(Rect2(a.p.round(), Vector2(2, 1) if int(float(a.ph) * 3.0) % 2 == 0 else Vector2(1, 2)), cc)
		elif night() > 0.2:
			var g := 0.5 + 0.5 * sin(float(a.ph) * 3.0)
			draw_rect(Rect2(a.p.round(), Vector2(2, 2)), Color(1, 0.95, 0.5, al * (0.4 + g * 0.6)))
	for p in fx:
		var c2: Color = p.c; c2.a = clampf(float(p.l) / float(p.l0) * 1.5, 0.0, 1.0)
		draw_rect(Rect2(p.p.round(), Vector2(p.s, p.s)), c2)
	for q in pops:
		var al2 := clampf(float(q.life) / 0.35, 0.0, 1.0)
		var tex: Texture2D = q.tex
		var w := tex.get_width()
		var base: Vector2 = q.p
		draw_texture(tex, Vector2(base.x - w / 2.0 - (6 if q.n != "" else 0), base.y - tex.get_height()), Color(1, 1, 1, al2))
		if q.n != "":
			var f := ThemeDB.fallback_font
			draw_string_outline(f, Vector2(base.x - 1, base.y - 2), q.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0, 0, 0, al2))
			draw_string(f, Vector2(base.x - 1, base.y - 2), q.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, al2))

func _mouse_tile() -> Vector2i:
	var w := get_global_mouse_position()
	return Vector2i(floori(w.x / TS), floori(w.y / TS))

func _draw_lights() -> void:
	var nt := night()
	if nt < 0.05: return
	var v := _view()
	var warm := SArt.soft(48, Color(1.0, 0.78, 0.4, 0.55), "glow_warm")
	for y in range(maxi(0, floori(v.position.y / TS) - 3), mini(NN - 1, ceili(v.end.y / TS) + 3)):
		for x in range(maxi(0, floori(v.position.x / TS) - 3), mini(NN - 1, ceili(v.end.x / TS) + 3)):
			var on := oname(y * NN + x)
			if on == "lantern" or on == "fire" or on == "hut":
				var fl := 0.85 + 0.15 * sin(t * 7.0 + x)
				var sz := 48.0 * (1.4 if on == "fire" else 1.0)
				var c := Color(1, 1, 1, nt * fl * (0.9 if on == "hut" else 1.0))
				_lights.draw_texture_rect(warm, Rect2(x * TS + 8 - sz / 2.0, y * TS + 6 - sz / 2.0, sz, sz), false, c)
	var gl := SArt.soft(16, Color(1, 0.95, 0.5, 0.9), "glow_fly")
	for a in amb:
		if a.k == "fly": _lights.draw_texture_rect(gl, Rect2(a.p - Vector2(5, 5), Vector2(10, 10)), false, Color(1, 1, 1, nt * (0.4 + 0.6 * sin(float(a.ph) * 3.0) * 0.5 + 0.3)))

# ---------------------------------------------------------------- leaving and travelling
func travel(p: Vector2i) -> void:
	for r in 6:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := Vector2(((p.x + dx) * TS) + 8, ((p.y + dy) * TS) + 12)
				if can_stand(c): pos = c; auto_tgt = null; cam.position = pos; Sfx.play("whoosh", 1.0, 0.6); return
	Sfx.play("nope")

func exit_to_menu() -> void:
	save(); finished.emit("menu")
