class_name Level
extends Node2D
## One landscape: find the lost baby, carry it to the Safe Tent, answer three questions, open the gate.

signal finished(result: String)      # "next" or "menu"

var bid := ""
var seed := 1
var st: Dictionary = {}               # saved progress for this landscape
var meta: Dictionary = {}             # {idx, total, name}
var hud: Hud
var B: Dictionary
var an := ""
var W: Dictionary
var P: Player
var cam: Camera2D
var t := 0.0
var cam_x := 0.0
var view_w := 480.0
var world_w := 0.0
var near_spot = null
var near_sign = null
var critters: Array = []
var fx: Array = []
var rng := RandomNumberGenerator.new()
var _trees: Array = []
var _hides: Array = []
var _sky
var _things
var _water
var _safe_baby: Sprite2D
var _tent: Sprite2D
var _shake := 0.0
var _cry_t := 3.0
var _busy := false
var _done := false
var _pending = null
var _pause: CanvasLayer
var _fade: ColorRect
var _hint_glow := 0.0
var pops: Array = []
var bubbles: Array = []
var _foliage
var _fg
var _post: ShaderMaterial

func _ready() -> void:
	B = Data.biomes[bid]; an = B.an
	rng.seed = seed ^ 0x5eed
	W = WorldGen.make(bid, seed, int(Data.edition.quiz_level))
	world_w = W.N * 16.0
	for k in ["searched", "got", "clues", "qa"]:
		if not st.has(k): st[k] = {}
	if not st.has("status"): st.status = "lost"
	if not st.has("gate_open"): st.gate_open = false
	if not st.has("stars"): st.stars = 0
	for s in W.spots: s.searched = st.searched.has(s.key)
	for g in W.gems: g.got = st.got.has(g.key)
	for q in W.clues: q.got = st.clues.has(q.key)
	for q in W.qs: q.done = st.qa.has(q.key)
	_build()
	var sx: float = 40.0 if not st.has("x") else float(st.x)
	P.position = Vector2(sx, gy(sx)); P.set_carry(an if st.status == "carried" else "")
	cam_x = sx; _camera(1.0)
	var tr = Data.save.trails.get(str(meta.get("ch", "1")), {})
	var done: Array = []
	for i in int(meta.total):
		var b = tr.get("order", [])[i] if i < tr.get("order", []).size() else ""
		done.append(tr.get("levels", {}).get(b, {}).get("status", "") == "safe")
	hud.setup(an, int(meta.idx), int(meta.total), done)
	hud.set_state(st.status)
	hud.title(B.name)
	st.told = true
	if st.status == "lost": Data.speak(Data.animals[an].note)
	Sfx.music("music_level")
	Sfx.ambience("amb_" + str(B.get("amb", "quiet")))

func _build() -> void:
	var sl := CanvasLayer.new(); sl.layer = -50; add_child(sl)
	_sky = Node2D.new(); _sky.set_script(load("res://scripts/sky.gd")); _sky.lv = self; sl.add_child(_sky)
	var g := Node2D.new(); g.set_script(load("res://scripts/ground.gd")); g.lv = self; add_child(g)
	for p in W.props:
		var s := Sprite2D.new(); s.centered = false; s.offset = -Data.PROP_ORIGIN
		s.texture = Data.prop(p.name, p.v); s.position = Vector2(p.x, gyc(p.col))
		s.z_index = -2 if p.k == "tree" else 1
		add_child(s)
		_trees.append({"n": s, "seed": p.seed, "tree": p.k == "tree"})
	_things = Node2D.new(); _things.set_script(load("res://scripts/things.gd")); _things.lv = self; _things.z_index = 2; add_child(_things)
	_tent = Sprite2D.new(); _tent.centered = false; _tent.offset = -Data.PROP_ORIGIN; _tent.texture = Data.prop("tent", 0)
	_tent.position = Vector2(tent_x(), gy(tent_x())); _tent.z_index = 1; add_child(_tent)
	_safe_baby = Sprite2D.new(); _safe_baby.centered = false; _safe_baby.offset = -Data.ANIMAL_ORIGIN
	_safe_baby.position = Vector2(tent_x() + 20, gy(tent_x() + 20)); _safe_baby.z_index = 1; _safe_baby.visible = st.status == "safe"
	_safe_baby.texture = Data.animal(an, true, 0); _safe_baby.flip_h = true; add_child(_safe_baby)
	for s in W.spots:
		var h := Node2D.new(); h.position = Vector2(s.x, gyc(s.col)); h.z_index = 3; add_child(h)
		var baby := Sprite2D.new(); baby.centered = false; baby.z_index = -1; h.add_child(baby)
		var pr := Sprite2D.new(); pr.centered = false; pr.offset = -Data.PROP_ORIGIN; pr.texture = Data.prop(s.type, 0); h.add_child(pr)
		_hides.append({"s": s, "n": h, "baby": baby, "base": h.position.x})
	_foliage = Node2D.new(); _foliage.set_script(load("res://scripts/foliage.gd")); _foliage.lv = self; _foliage.z_index = 4; add_child(_foliage)
	P = Player.new(); P.lv = self; P.z_index = 5; add_child(P)
	P.jumped.connect(func(): _puff(P.position, 3, Color(1, 1, 1), 18.0))
	P.landed.connect(func(v: float): _puff(P.position, int(clampf(v / 80.0, 2, 7)), Color(1, 1, 1), 30.0); Sfx.play("land", 1.0, 0.7))
	P.stepped.connect(func(): Sfx.play("step", randf_range(0.8, 1.2), 0.6); if is_water_at(P.position.x): _puff(P.position, 2, Color("#bfe6ff"), 24.0))
	_water = Node2D.new(); _water.set_script(load("res://scripts/water.gd")); _water.lv = self; _water.z_index = 6; add_child(_water)
	cam = Camera2D.new(); cam.limit_left = 0; cam.limit_right = int(world_w); add_child(cam); cam.make_current()
	_make_weather()
	_fg = Node2D.new(); _fg.set_script(load("res://scripts/foreground.gd")); _fg.lv = self; _fg.z_index = 20; add_child(_fg)
	_make_post()
	var fl := CanvasLayer.new(); fl.layer = 60; add_child(fl)
	_fade = ColorRect.new(); _fade.color = Color(0, 0, 0, 1); _fade.set_anchors_preset(Control.PRESET_FULL_RECT); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.5)

## Lighting and colour for the whole scene (sits under the HUD so icons stay crisp).
func _make_post() -> void:
	var pl := CanvasLayer.new(); pl.layer = 5; add_child(pl)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new(); _post.shader = load("res://shaders/post.gdshader"); r.material = _post; pl.add_child(r)
	var bot := Color(B.sky[1])
	var tint := Color(1, 1, 1).lerp(bot, 0.12)
	var m := maxf(tint.r, maxf(tint.g, tint.b))
	_post.set_shader_parameter("tint", Vector3(tint.r / m, tint.g / m, tint.b / m) * 1.03)
	var night := int(B.get("night", 0)) == 1
	_post.set_shader_parameter("night", 0.75 if night else 0.0)
	_post.set_shader_parameter("sun_col", Vector4(0.75, 0.85, 1.0, 0.08) if night else Vector4(1.0, 0.92, 0.65, 0.16))

func _soft_dot(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := (sz - 1) / 2.0
	for y in sz: for x in sz:
		var d := Vector2(x - c, y - c).length() / (c + 0.5)
		if d < 1.0: img.set_pixel(x, y, Color(1, 1, 1, clampf(1.2 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _leaf() -> ImageTexture:
	var img := Image.create(4, 3, false, Image.FORMAT_RGBA8)
	for p in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 2)]: img.set_pixelv(p, Color.WHITE)
	return ImageTexture.create_from_image(img)

func _make_weather() -> void:
	# gentle floating motes of light everywhere, for atmosphere
	var m := CPUParticles2D.new()
	m.local_coords = false; m.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; m.emission_rect_extents = Vector2(220, 70)
	m.position = Vector2(0, -10); m.amount = 18; m.lifetime = 9.0; m.gravity = Vector2(1.5, -1.0)
	m.initial_velocity_min = 1; m.initial_velocity_max = 4; m.spread = 180.0; m.texture = _soft_dot(3)
	m.color = Color(1, 1, 0.85, 0.45) if int(B.get("night", 0)) == 0 else Color(1, 0.9, 0.5, 0.7)
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.3, Color.WHITE); g.add_point(0.7, Color.WHITE); m.color_ramp = g
	cam.add_child(m); m.emitting = true; m.preprocess = 8.0
	var k: String = str(B.get("fx", ""))
	if k == "": return
	var p := CPUParticles2D.new()
	p.local_coords = false; p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(300, 2)
	p.position = Vector2(0, -105); p.direction = Vector2(0, 1); p.spread = 20.0
	p.scale_amount_min = 0.7; p.scale_amount_max = 1.2; p.texture = _soft_dot(4)
	match k:
		"snow": p.amount = 70; p.lifetime = 7.0; p.gravity = Vector2(4, 16); p.initial_velocity_min = 4; p.initial_velocity_max = 10; p.color = Color(1, 1, 1, 0.9)
		"leaves": p.amount = 22; p.lifetime = 8.0; p.gravity = Vector2(6, 12); p.initial_velocity_min = 3; p.initial_velocity_max = 8; p.color = Color("#6cc24a"); p.texture = _leaf(); p.angle_min = -180; p.angle_max = 180; p.angular_velocity_min = -60; p.angular_velocity_max = 60; p.scale_amount_min = 1.0; p.scale_amount_max = 1.0
		"dust": p.amount = 30; p.lifetime = 6.0; p.gravity = Vector2(-16, 3); p.initial_velocity_min = 2; p.initial_velocity_max = 8; p.color = Color(0.9, 0.75, 0.5, 0.55); p.emission_rect_extents = Vector2(300, 120); p.position = Vector2(280, 0)
		"sparkle": p.amount = 26; p.lifetime = 2.5; p.gravity = Vector2(0, -2); p.initial_velocity_min = 1; p.initial_velocity_max = 5; p.color = Color(1, 1, 1, 0.7); p.emission_rect_extents = Vector2(300, 90); p.position = Vector2(0, 20)
		"fireflies": p.amount = 22; p.lifetime = 4.0; p.gravity = Vector2(0, -3); p.initial_velocity_min = 2; p.initial_velocity_max = 8; p.color = Color("#ffe27a"); p.emission_rect_extents = Vector2(300, 60); p.position = Vector2(0, 40)
		_: p.queue_free(); return
	cam.add_child(p); p.emitting = true; p.preprocess = 4.0

# ---------- the ground ----------
func gyc(c: int) -> float: return WorldGen.GB + W.h[clampi(c, 0, W.N - 1)] * 16.0
func col(x: float) -> int: return clampi(int(floor(x / 16.0)), 0, W.N - 1)
func gy(x: float) -> float: return gyc(col(x))
func is_water_at(x: float) -> bool: return W.water[col(x)] == 1
func tent_x() -> float: return W.tent_col * 16.0 + 8.0
func gate_x() -> float: return W.gate_col * 16.0

## The ground under the ranger's feet, counting ledges he is standing on or falling onto.
func floor_at(x: float, y: float) -> float:
	var f: float = minf(gy(x - 4.0), gy(x + 4.0))
	for p in W.plats:
		if x > p.x0 - 4.0 and x < p.x1 + 4.0 and p.y < f and y <= p.y + 0.5: f = p.y
	return f

func ground_line() -> float:
	var vh := get_viewport().get_visible_rect().size.y
	return vh - roundf(maxf(56.0, vh * 0.28))

## The gate stays shut until the baby is safe.
func gate_limit(x0: float, x1: float) -> float:
	var gx := gate_x() - 5.0
	if not st.gate_open and x0 <= gx and x1 > gx:
		_gate_hint()
		return gx
	return x1

func _gate_hint() -> void:
	if t - _hint_glow < 2.5: return
	_hint_glow = t
	Sfx.play("nope", 1.0, 0.8)
	bubble(Vector2(gate_x() + 8.0, gyc(W.gate_col) - 40.0), Icons.baby_shadow(an) if st.status == "lost" else Icons.tex("tent"), 2.4, true)

# ---------- each frame ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.04)
	t += dt
	var live := not _busy and not _done
	P.frozen = not live
	P.tick(dt)
	_camera(dt)
	if live: _interact(dt)
	_update_sprites(dt)
	_update_fx(dt)
	_sky.queue_redraw(); _things.queue_redraw(); _water.queue_redraw(); _foliage.queue_redraw(); _fg.queue_redraw()
	hud.set_counts(Data.save.gems, Data.save.get("hints", 3)); hud.set_state(st.status)
	_update_pops(dt)
	if _post:
		var vs := get_viewport().get_visible_rect().size
		var sp := get_viewport().get_canvas_transform() * (P.position - Vector2(0, 12))
		_post.set_shader_parameter("lamp", Vector2(sp.x / vs.x, sp.y / vs.y))
		_post.set_shader_parameter("aspect", vs.x / vs.y)
		_post.set_shader_parameter("sun", Vector2(0.76, 30.0 / vs.y))
	var hs: int = Data.save.get("hints", 3)
	var mx := 3
	if hs < mx:
		_hint_regen += dt
		if _hint_regen > 30.0: _hint_regen = 0.0; Data.save.hints = hs + 1
var _hint_regen := 0.0

func _camera(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	view_w = vs.x
	var tx: float = P.position.x + P.face * 34.0
	tx = clampf(tx, vs.x * 0.5, world_w - vs.x * 0.5)
	cam_x += (tx - cam_x) * (1.0 - exp(-5.0 * dt))
	var cy := WorldGen.GB - ground_line() + vs.y * 0.5
	_shake = maxf(0.0, _shake - dt * 14.0)
	cam.position = Vector2(roundf(cam_x), roundf(cy))
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.05 else Vector2.ZERO

func _interact(dt: float) -> void:
	var a := P.position
	# nearest hiding place and Ranger Sign
	near_spot = null; near_sign = null
	var bd := 20.0
	for s in W.spots:
		if s.searched: continue
		var dd: float = absf(s.x - a.x)
		if dd < bd and absf(gy(s.x) - a.y) < 64.0: bd = dd; near_spot = s
	for q in W.qs:
		if not q.done and absf(q.x - a.x) < 14.0 and absf(gy(q.x) - a.y) < 64.0: near_sign = q
	if near_sign != null and near_spot != null:
		if absf(near_sign.x - a.x) < bd: near_spot = null
		else: near_sign = null
	# treasure
	for g in W.gems:
		if g.got or absf(g.x - a.x) > 10.0: continue
		if absf(g.y - (a.y - 12.0)) < 17.0:
			g.got = true; st.got[g.key] = true; add_gems(1); Sfx.play("gem")
			_sparkle(Vector2(g.x, g.y), Color("#7cf0ff"), 6)
	# clues
	if st.status == "lost":
		var sp = baby_spot()
		for q in W.clues:
			if q.got or absf(q.x - a.x) > 9.0 or not P.on_ground: continue
			q.got = true; st.clues[q.key] = true
			var dd: float = sp.x - a.x
			if absf(dd) < 120.0: pop(a - Vector2(0, 34), Icons.tex("heart"))
			else: hud.show_arrow(1 if dd > 0.0 else -1, 3.0, Icons.tex("paw"))
			Sfx.play("sparkle", 1.0, 0.7)
		# the baby wiggles and cries so the ranger can find it
		_cry_t -= dt
		if _cry_t <= 0.0:
			_cry_t = 4.0 + randf() * 2.0
			var dd: float = absf(sp.x - a.x)
			sp.pop = 0.8; sp.shake = 0.5
			if dd < 320.0:
				Sfx.play("cry", 1.0 + (hash(an) % 5) * 0.08, clampf(1.0 - dd / 400.0, 0.2, 1.0))
	for s in W.spots:
		if s.shake > 0.0: s.shake -= dt
		if s.pop > 0.0: s.pop -= dt
	# actions
	if Input.is_action_just_pressed("search"): _search_pressed()
	if Input.is_action_just_pressed("hint"): hint()
	if _pending != null and P.auto_x == null and absf(_pending.x - P.position.x) < 8.0:
		var pd = _pending; _pending = null
		if pd.has("content"): _search(pd) 
		else: ask_sign(pd)
	# carrying the baby into the tent
	if P.carrying != "" and absf(a.x - tent_x()) < 14.0: deliver()
	# leave through the open gate
	if st.gate_open and a.x > (WorldGen.BW + 2) * 16.0: _complete()

func _search_pressed() -> void:
	if near_spot != null: _search(near_spot)
	elif near_sign != null: ask_sign(near_sign)

func baby_spot():
	for s in W.spots:
		if s.content == "baby": return s
	return null

func add_gems(n: int) -> void:
	for i in n:
		Data.save.gems += 1
		st.gems = int(st.get("gems", 0)) + 1
		Data.save.gem_n = int(Data.save.get("gem_n", 0)) + 1
		if Data.save.gem_n % 5 == 0:
			Data.save.hints = int(Data.save.get("hints", 3)) + 1
			Sfx.play("hint", 1.0, 0.7)

# ---------- searching ----------
func _search(s: Dictionary) -> void:
	if s.searched or P.search_t > 0.0: return
	P.auto_x = null; P.search_t = 0.7; s.shake = 0.6
	Sfx.play("rustle")
	await get_tree().create_timer(0.7).timeout
	if _done: return
	s.searched = true; st.searched[s.key] = true
	var c: String = s.content
	var pos := Vector2(s.x, gyc(s.col) - 12)
	if c == "baby":
		st.status = "carried"; P.set_carry(an); P.cheer_t = 1.6
		Sfx.play("found"); _sparkle(pos, Color("#ffe27a"), 16)
		for k in 3: pop(pos + Vector2(-10 + k * 10, -10 - k * 4), Icons.tex("heart"), "", 1.4 + k * 0.15)
		hud.show_arrow(1, 4.0, Icons.tex("tent"))
		Data.speak("You found the baby %s! Take it to the Safe Tent." % Data.animals[an].baby)
	elif c.begins_with("decoy:"):
		var kind := c.substr(6)
		critters.append({"x": s.x, "y": gyc(s.col), "by": gyc(s.col), "vx": randf_range(14, 30) * (1 if randf() < 0.5 else -1), "t": 0.0, "kind": kind})
		Sfx.play("pop", 1.2)
	elif c == "hint":
		var sp = baby_spot()
		var dd: float = sp.x - P.position.x
		hud.show_arrow(1 if dd > 0 else -1, 4.0, Icons.tex("paw")); Sfx.play("sparkle", 1.0, 0.7)
	else:
		_puff(pos + Vector2(0, 8), 5, Color(1, 1, 1, 0.8), 20.0); Sfx.play("pop", 0.8, 0.6)
	save_progress()

func hint() -> void:
	var left: int = Data.save.get("hints", 3)
	if st.status == "safe": return
	if left <= 0: hud.bulb_nope(); Sfx.play("nope", 1.0, 0.8); return
	Data.save.hints = left - 1
	var target: float = tent_x() if st.status == "carried" else baby_spot().x
	var dd: float = target - P.position.x
	hud.show_arrow(1 if dd > 0 else -1, 4.0, Icons.tex("tent") if st.status == "carried" else Icons.baby_shadow(an)); Sfx.play("hint")
	if st.status == "lost":
		for s in W.spots:
			if not s.searched and absf(s.x - target) < 40: s.shake = 1.2

# ---------- Ranger Signs and the Safe Tent ----------
func ask_sign(q: Dictionary) -> void:
	if _busy: return
	_busy = true
	var z := Quiz.open(self, Icons.tex("gem"), Data.questions(1, rng, an), "+3")
	z.finished.connect(func(_m):
		q.done = true; st.qa[q.key] = true; add_gems(3); Sfx.play("gem")
		_sparkle(Vector2(q.x, gyc(q.col) - 20), Color("#7cf0ff"), 14); pop(Vector2(q.x, gyc(q.col) - 34), Icons.tex("gem"), "+3", 1.6)
		_busy = false; save_progress())

func deliver() -> void:
	if _busy: return
	_busy = true; P.set_carry("")
	_safe_baby.visible = true
	var nm: String = Data.animals[an].name
	var z := Quiz.open(self, Icons.baby(an), Data.questions(3, rng, an))
	z.finished.connect(func(m: int):
		st.status = "safe"; st.gate_open = true; st.stars = 3 if m == 0 else (2 if m <= 2 else 1)
		if not Data.save.rescued.has(an): Data.save.rescued.append(an)
		Sfx.play("safe"); _sparkle(Vector2(tent_x(), gy(tent_x()) - 20), Color("#ffe27a"), 18)
		P.cheer_t = 2.0; save_progress()
		await _stars_card(st.stars, str(Data.animals[an].fact).split(". ")[0].split(", and ")[0].split(", but ")[0].trim_suffix(".").trim_suffix("!") + "!", nm)
		Sfx.play("gate", 1.0, 0.7)
		_busy = false)

func _complete() -> void:
	if _done: return
	_done = true; save_progress()
	var tw := create_tween(); tw.tween_interval(0.3); tw.tween_property(_fade, "color:a", 1.0, 0.5)
	await tw.finished
	finished.emit("next")

## A small floating picture (and optional number) that drifts up and fades.
func pop(p: Vector2, tex: Texture2D, n: String = "", life: float = 1.2) -> void:
	pops.append({"p": p, "tex": tex, "n": n, "life": life})

## A thought bubble with a picture in it above something in the world.
func bubble(p: Vector2, tex: Texture2D, life: float = 2.0, lock: bool = false) -> void:
	bubbles.clear(); bubbles.append({"p": p, "tex": tex, "life": life, "lock": lock})

func _update_pops(dt: float) -> void:
	for i in range(pops.size() - 1, -1, -1):
		pops[i].life -= dt; pops[i].p.y -= dt * 14.0
		if pops[i].life <= 0.0: pops.remove_at(i)
	for i in range(bubbles.size() - 1, -1, -1):
		bubbles[i].life -= dt
		if bubbles[i].life <= 0.0: bubbles.remove_at(i)

## The calm "well done" card: the baby, up to three stars and one short animal fact.
func _stars_card(stars: int, fact: String, nm: String) -> void:
	var cl := CanvasLayer.new(); cl.layer = 30; add_child(cl)
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.04, 0.08, 0.0); dim.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(dim)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(c)
	var p := UI.panel(); p.custom_minimum_size = Vector2(230, 0); c.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 6); v.add_child(row)
	var bt: Texture2D = Icons.baby(an)
	var bi := TextureRect.new(); bi.texture = bt; bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bi.custom_minimum_size = bt.get_size() * 2.0; row.add_child(bi)
	var hi := TextureRect.new(); hi.texture = Icons.tex("heart"); hi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; hi.custom_minimum_size = Vector2(14, 12); hi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; row.add_child(hi)
	var sr := HBoxContainer.new(); sr.alignment = BoxContainer.ALIGNMENT_CENTER; sr.add_theme_constant_override("separation", 4); v.add_child(sr)
	var srs: Array = []
	for k in 3:
		var s := TextureRect.new(); s.texture = Icons.tex("star_off"); s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.custom_minimum_size = Vector2(18, 18); s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; s.pivot_offset = Vector2(9, 9); sr.add_child(s); srs.append(s)
	var f := UI.label(fact, 9); f.custom_minimum_size = Vector2(210, 0); v.add_child(f)
	var ok := Button.new(); ok.icon = Icons.tex("tick"); ok.theme = UI.theme(); ok.custom_minimum_size = Vector2(44, 20); ok.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var oc := CenterContainer.new(); oc.add_child(ok); v.add_child(oc)
	p.modulate.a = 0.0
	var tw := create_tween(); tw.tween_property(dim, "color:a", 0.35, 0.5); tw.parallel().tween_property(p, "modulate:a", 1.0, 0.6)
	await tw.finished
	Data.speak("%s is safe! %s" % [nm, fact])
	for k in stars:
		await get_tree().create_timer(0.45).timeout
		srs[k].texture = Icons.tex("star"); srs[k].scale = Vector2(1.4, 1.4)
		create_tween().tween_property(srs[k], "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)
		Sfx.play("star", [1.0, 1.122, 1.335][k], 0.7)
	ok.grab_focus()
	var closed := [false]
	ok.pressed.connect(func(): closed[0] = true)
	var waited := 0.0
	while not closed[0] and waited < 9.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var tw2 := create_tween(); tw2.tween_property(p, "modulate:a", 0.0, 0.4); tw2.parallel().tween_property(dim, "color:a", 0.0, 0.4)
	await tw2.finished
	cl.queue_free()

func save_progress() -> void:
	st.x = P.position.x
	Data.write_save()

# ---------- sprites and effects ----------
func _update_sprites(dt: float) -> void:
	for tr in _trees:
		if tr.tree: tr.n.skew = sin(t * 1.2 + tr.seed) * 0.025
	var pk_base: int = 5 if int(Data.edition.quiz_level) > 0 else 8
	for h in _hides:
		var s = h.s
		h.n.position.x = h.base + (roundf(sin(t * 50.0) * 1.5) if s.shake > 0.0 else 0.0)
		var b: Sprite2D = h.baby
		if s.content == "baby" and st.status == "lost" and not s.searched:
			var pk: int = pk_base + (4 if s.pop > 0.0 else 0)
			var bh: int = int(Data.baby_h.get(an, 10))
			var src := Data.animal(an, true, 0)
			var r := Rect2(src.region.position.x, src.region.position.y + 54 - bh, 72, pk)
			var at := AtlasTexture.new(); at.atlas = src.atlas; at.region = r
			b.texture = at; b.offset = Vector2(-36, 0)
			b.position = Vector2(0, -float(Data.prop_h.get(s.type, 12)) - pk); b.visible = true
		else: b.visible = false
	if _safe_baby.visible:
		var hop := -2.0 if absf(sin(t * 3.0)) > 0.9 else 0.0
		_safe_baby.position.y = gy(tent_x() + 20) + hop
		_safe_baby.texture = Data.animal(an, true, int(t * 2) % 2)
	for i in range(critters.size() - 1, -1, -1):
		var c = critters[i]
		c.t += dt; c.x += c.vx * dt
		var fly: bool = c.kind in ["butterfly", "bird"]
		c.y = c.by - (absf(sin(c.t * 9.0)) * 7.0 if not fly else 0.0) - (c.t * 26.0 if fly else 0.0)
		if c.t > 3.0: critters.remove_at(i)

func _puff(pos: Vector2, n: int, col: Color, spread: float) -> void:
	for i in n:
		fx.append({"p": pos + Vector2(randf_range(-4, 4), -1), "v": Vector2(randf_range(-spread, spread), randf_range(-spread * 0.7, -4)), "life": 0.35, "ttl": 0.35, "col": col, "size": 2, "g": 40.0})

func _sparkle(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU; var sp := randf_range(20, 70)
		fx.append({"p": pos, "v": Vector2(cos(a), sin(a)) * sp, "life": 0.7, "ttl": 0.7, "col": col, "size": 2, "g": 60.0})

func _update_fx(dt: float) -> void:
	for i in range(fx.size() - 1, -1, -1):
		var f = fx[i]
		f.life -= dt
		if f.life <= 0.0: fx.remove_at(i); continue
		f.v.y += f.g * dt; f.p += f.v * dt

# ---------- tap or click to walk and search ----------
func _unhandled_input(e: InputEvent) -> void:
	if _busy or _done: return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var vs := get_viewport().get_visible_rect().size
		if DisplayServer.is_touchscreen_available() and e.position.y > vs.y * 0.78: return
		var w := get_global_mouse_position()
		for s in W.spots:
			if not s.searched and absf(s.x - w.x) < 18.0 and absf(gyc(s.col) - w.y) < 40.0:
				P.auto_x = s.x; _pending = s; return
		for q in W.qs:
			if not q.done and absf(q.x - w.x) < 14.0 and absf(gyc(q.col) - w.y) < 40.0:
				P.auto_x = q.x; _pending = q; return
		_pending = null; P.auto_x = clampf(w.x, 10.0, world_w - 10.0)

# ---------- pause ----------
func toggle_pause() -> void:
	if _pause != null: _close_pause(); return
	if _busy or _done: return
	_busy = true
	_pause = CanvasLayer.new(); _pause.layer = 40; add_child(_pause)
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.55); dim.set_anchors_preset(Control.PRESET_FULL_RECT); _pause.add_child(dim)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); _pause.add_child(c)
	var p := UI.panel(); c.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v)
	v.add_child(UI.label("PAUSED", 14))
	var b1 := UI.button("Keep playing", 170, 22); b1.pressed.connect(_close_pause); v.add_child(b1)
	var b2 := UI.button("Reading aloud: %s" % ("ON" if Data.read_aloud else "OFF"), 170, 22)
	b2.pressed.connect(func(): Data.read_aloud = not Data.read_aloud; b2.text = "Reading aloud: %s" % ("ON" if Data.read_aloud else "OFF"); Data.write_save()); v.add_child(b2)
	var bv := UI.button("Voice: %s" % ("Aled" if Data.welsh_voice else "Clear"), 170, 22)
	bv.pressed.connect(func(): Data.set_welsh(not Data.welsh_voice); bv.text = "Voice: %s" % ("Aled" if Data.welsh_voice else "Clear"); Data.speak("Hello! Let's find the baby animals.", true)); v.add_child(bv)
	var b3 := UI.button("Sound: %s" % ("OFF" if Sfx.muted else "ON"), 170, 22)
	b3.pressed.connect(func(): Sfx.muted = not Sfx.muted; b3.text = "Sound: %s" % ("OFF" if Sfx.muted else "ON")); v.add_child(b3)
	var b4 := UI.button("Back to the main menu", 170, 22); b4.pressed.connect(func(): save_progress(); finished.emit("menu")); v.add_child(b4)
	b1.grab_focus()

func _close_pause() -> void:
	if _pause: _pause.queue_free(); _pause = null
	_busy = false

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"): toggle_pause(); get_viewport().set_input_as_handled()
