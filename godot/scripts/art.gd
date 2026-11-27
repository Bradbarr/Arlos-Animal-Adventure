class_name SArt
extends RefCounted
## All the pictures the Sanctuary draws itself: ground tiles, things you build, tool and food icons.
## Everything is painted into small images once and kept.

static var _c := {}

# ---------------------------------------------------------------- ground
const FC := {
	0: ["#6dbb4a", "#5aa23c", "#8bd266"], 1: ["#cdb85f", "#b8a24c", "#e2d283"], 2: ["#eaf2fa", "#cfdff0", "#ffffff"],
	3: ["#ecd698", "#dcc382", "#f8e8b8"], 4: ["#76583b", "#5f452c", "#92704d"], 5: ["#8f949c", "#767b84", "#aab0b8"],
	6: ["#423a48", "#2f2a35", "#5a4c60"], 7: ["#418f40", "#337a35", "#5aa951"], 9: ["#5c3d22", "#46301a", "#70502e"],
	11: ["#8a6a3a", "#6f522b", "#a98341"], 12: ["#7c8c48", "#68773a", "#92a45a"], 14: ["#cf7040", "#b85c32", "#e48c5a"],
}
const WC := [["#4fbfe0", "#74d4ec", "#3aa6cc"], ["#3b8fd8", "#5cabe8", "#2e78c0"], ["#2a66b8", "#3d80d0", "#1f52a0"]]

static func col(g: int) -> Color: return Color(FC[g][0]) if FC.has(g) else Color("#3f8fdc")

static func floor_img(g: int, v: int, depth: int = 0) -> Image:
	var key := "f%d_%d_%d" % [g, v, depth]
	if _c.has(key): return _c[key]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var pal: Array = WC[depth] if g == SD.G_WATER else FC[g]
	var base := Color(pal[0]); var shade := Color(pal[1]); var lit := Color(pal[2])
	if g != SD.G_WATER:
		# three tones so big patches of ground look natural
		var amt: float = [-0.08, 0.0, 0.07][depth]
		if amt < 0.0: base = base.darkened(-amt); shade = shade.darkened(-amt); lit = lit.darkened(-amt)
		elif amt > 0.0: base = base.lightened(amt); shade = shade.lightened(amt); lit = lit.lightened(amt)
	for y in 16:
		for x in 16:
			var h := SD.hash2(x + v * 16, y, g * 3 + 1)
			var c := base
			if h < 0.16: c = shade
			elif h > 0.9: c = lit
			img.set_pixel(x, y, c)
	var R := func(i: int) -> int: return int(SD.hash2(i, v, g + 40) * 15.0)
	match g:
		0:
			for k in 5:
				var x: int = R.call(k * 2); var y: int = 1 + R.call(k * 2 + 1) % 13
				img.set_pixel(x, y, lit); img.set_pixel(x, y + 1, lit.lerp(base, 0.3)); img.set_pixel(x, y + 2, shade)
			if v == 3: img.set_pixel(R.call(31), R.call(32), Color("#fff4c0"))
		1:
			for k in 4:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				for i in 4: if x + i < 16: img.set_pixel(x + i, y, lit)
		2:
			for k in 3: img.set_pixel(R.call(k * 2), R.call(k * 2 + 1), Color("#bfd8f2"))
			for k in 2: img.set_pixel(R.call(k + 50), R.call(k + 60), Color.WHITE)
		3, 14:
			for k in 3:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				for i in 5: if x + i < 16: img.set_pixel(x + i, clampi(y + (1 if i % 4 == 2 else 0), 0, 15), shade)
		4:
			for k in 3:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				for dx in 2: for dy in 2: if x + dx < 16 and y + dy < 16: img.set_pixel(x + dx, y + dy, shade.darkened(0.2))
			img.set_pixel(R.call(70), R.call(71), lit)
		5:
			for k in 2:
				var x: int = R.call(k * 2); var y: int = 2 + R.call(k * 2 + 1) % 10
				for i in 5: if x + i < 16: img.set_pixel(x + i, clampi(y + i / 2, 0, 15), shade.darkened(0.25))
			img.set_pixel(R.call(80), R.call(81), lit); img.set_pixel(R.call(80) + 1, R.call(81), lit)
		6:
			for k in 3:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				img.set_pixel(x, y, Color("#ff8a3a")); if x + 1 < 16: img.set_pixel(x + 1, y, Color("#d85a22"))
		7:
			for k in 4:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				img.set_pixel(x, y, lit); if y + 1 < 16: img.set_pixel(x, y + 1, shade.darkened(0.2))
		11:
			var lc := [Color("#c8782c"), Color("#a8492a"), Color("#d6a23a")]
			for k in 4:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				var c: Color = lc[k % 3]
				for i in 3: if x + i < 16: img.set_pixel(x + i, y, c)
				if x + 1 < 16 and y + 1 < 16: img.set_pixel(x + 1, y + 1, c.darkened(0.25))
		12:
			for k in 4:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				img.set_pixel(x, y, Color("#a878b8")); if y + 1 < 16: img.set_pixel(x, y + 1, Color("#7a4f8e"))
		9:
			for i in 16:
				img.set_pixel(i, 0, shade.darkened(0.4)); img.set_pixel(0, i, shade.darkened(0.4))
				img.set_pixel(i, 1, shade.darkened(0.2)); img.set_pixel(1, i, shade.darkened(0.2))
				img.set_pixel(i, 15, lit); img.set_pixel(15, i, lit)
		8:
			for k in 2:
				var x: int = R.call(k * 2); var y: int = R.call(k * 2 + 1)
				for i in 3: if x + i < 16: img.set_pixel(x + i, y, Color(pal[1]))
	_c[key] = img
	return img

static func tile_color(g: int, depth: int = 0) -> Color:
	if g == SD.G_WATER: return Color(WC[depth][0])
	return Color(FC[g][0]) if FC.has(g) else Color.MAGENTA

# ---------------------------------------------------------------- soft shapes
static func soft(sz: int, c: Color, key: String) -> ImageTexture:
	if _c.has(key): return _c[key]
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var r := sz * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length() / r
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a * a * c.a))
	var t := ImageTexture.create_from_image(img)
	_c[key] = t
	return t

static func shadow() -> ImageTexture:
	if _c.has("shadow"): return _c["shadow"]
	var img := Image.create(24, 10, false, Image.FORMAT_RGBA8)
	for y in 10:
		for x in 24:
			var d := Vector2((x + 0.5 - 12.0) / 12.0, (y + 0.5 - 5.0) / 5.0).length()
			img.set_pixel(x, y, Color(0.05, 0.08, 0.1, clampf(1.0 - d, 0.0, 1.0) * 0.38))
	var t := ImageTexture.create_from_image(img)
	_c["shadow"] = t
	return t

# ---------------------------------------------------------------- built things
const OX := 8     # a thing's picture is 32x32 with the tile starting here
const OY := 12

static func _px(img: Image, x: int, y: int, c: Color) -> void:
	x += OX; y += OY
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height(): img.set_pixel(x, y, c)

static func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x + OX, y + OY, w, h), c)

## A chunky box: dark outline, a light top edge and a shaded bottom edge.
static func _box(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	_fill(img, x, y, w, h, c.darkened(0.5))
	if w > 2 and h > 2:
		_fill(img, x + 1, y + 1, w - 2, h - 2, c)
		_fill(img, x + 1, y + 1, w - 2, 1, c.lightened(0.28))
		_fill(img, x + 1, y + h - 2, w - 2, 1, c.darkened(0.22))

static func _new() -> Image: return Image.create(32, 36, false, Image.FORMAT_RGBA8)

const WOOD := Color("#c79a5a")
const WOOD2 := Color("#a8743a")
const WOOD3 := Color("#8a5a2a")

static func _tex(key: String, img: Image) -> ImageTexture:
	var t := ImageTexture.create_from_image(img)
	_c[key] = t
	return t

## mask: 1 up, 2 down, 4 left, 8 right (neighbouring fences and gates)
static func fence(mask: int) -> ImageTexture:
	var key := "fence%d" % mask
	if _c.has(key): return _c[key]
	var im := _new()
	var rail := WOOD2
	if mask & 1: _box(im, 7, -2, 2, 8, rail)
	if mask & 2: _box(im, 7, 9, 2, 8, rail)
	if mask & 4:
		_box(im, 0, 5, 8, 2, rail); _box(im, 0, 10, 8, 2, rail)
	if mask & 8:
		_box(im, 8, 5, 8, 2, rail); _box(im, 8, 10, 8, 2, rail)
	_box(im, 6, 1, 4, 14, WOOD)
	_fill(im, 7, 0, 2, 1, WOOD.lightened(0.3))
	return _tex(key, im)

static func gate(horizontal: bool) -> ImageTexture:
	var key := "gate%s" % horizontal
	if _c.has(key): return _c[key]
	var im := _new()
	if horizontal:
		_box(im, 0, 1, 3, 14, WOOD3); _box(im, 13, 1, 3, 14, WOOD3)
		_box(im, 3, 4, 10, 9, Color("#e0bd78")); _fill(im, 3, 8, 10, 1, WOOD2); _fill(im, 10, 9, 2, 2, Color("#ffd23f"))
	else:
		_box(im, 6, -1, 4, 4, WOOD3); _box(im, 6, 13, 4, 4, WOOD3)
		_box(im, 6, 3, 4, 10, Color("#e0bd78")); _fill(im, 7, 8, 2, 2, Color("#ffd23f"))
	return _tex(key, im)

static func thing(name: String) -> ImageTexture:
	if _c.has("t_" + name): return _c["t_" + name]
	var im := _new()
	match name:
		"trough", "troughf":
			_box(im, 1, 6, 14, 8, Color("#9a6a3a"))
			_fill(im, 3, 8, 10, 4, Color("#3f8fdc") if name == "troughf" else Color("#4a2e18"))
			if name == "troughf": _fill(im, 4, 8, 4, 1, Color("#9bd8ff"))
		"bowl", "bowlf":
			_box(im, 3, 9, 10, 5, Color("#b98545")); _fill(im, 4, 10, 8, 1, Color("#5a3a1a"))
		"shelter":
			_box(im, 1, 4, 14, 11, Color("#b98545")); _box(im, 4, 8, 8, 7, Color("#3a2a1a"))
			_box(im, -1, -3, 18, 8, Color("#b8483c")); _fill(im, 2, -5, 12, 2, Color("#c9584a"))
		"logpile":
			_box(im, 0, 9, 8, 6, Color("#7a4f2a")); _box(im, 8, 9, 8, 6, Color("#7a4f2a")); _box(im, 4, 3, 8, 7, Color("#8a5a30"))
			_fill(im, 1, 11, 2, 2, Color("#d8aa6a")); _fill(im, 9, 11, 2, 2, Color("#d8aa6a")); _fill(im, 5, 5, 2, 2, Color("#d8aa6a"))
		"bughotel":
			_box(im, 1, -2, 14, 17, Color("#a07040")); _box(im, -1, -5, 18, 4, Color("#8a4a2a"))
			for a in 3:
				for b in 3: _fill(im, 3 + a * 4, 2 + b * 4, 2, 2, Color("#5a3a1a") if (a + b) % 2 == 0 else Color("#e8cc88"))
		"lantern":
			_fill(im, 7, 6, 2, 9, Color("#555a62")); _box(im, 5, 0, 6, 7, Color("#ffd23f")); _fill(im, 7, 2, 2, 3, Color("#fff8d0")); _fill(im, 4, -1, 8, 1, Color("#3a3d44"))
		"bench":
			_box(im, 1, 6, 14, 3, WOOD); _box(im, 1, 1, 14, 3, Color("#b98545")); _fill(im, 2, 9, 2, 6, WOOD3); _fill(im, 12, 9, 2, 6, WOOD3)
		"flag":
			_fill(im, 4, -6, 2, 21, WOOD3); _box(im, 6, -5, 9, 6, Color("#e5342b")); _fill(im, 8, -3, 3, 2, Color.WHITE)
		"ball":
			_box(im, 4, 7, 8, 8, Color("#e5342b")); _fill(im, 5, 10, 6, 2, Color.WHITE); _fill(im, 7, 8, 2, 6, Color("#ffd23f"))
		"cave":
			_box(im, -3, -3, 22, 18, Color("#7f838b")); _box(im, 0, -8, 16, 7, Color("#8f939b")); _box(im, 4, -11, 8, 4, Color("#a2a6ae"))
			_box(im, 4, 4, 8, 11, Color("#1c1c24"))
		"sap", "sapf", "sapp":
			_fill(im, 7, 9, 2, 6, Color("#7a4f2a"))
			var lc := Color("#3f9a3a") if name == "sapp" else Color("#55bb48")
			_box(im, 4, 3, 8, 7, lc); _fill(im, 6, 1, 4, 2, lc.lightened(0.2))
			if name == "sapf": _fill(im, 5, 5, 2, 2, Color("#e5342b"))
		"bowl_food":
			pass
		"gate_h": pass
	return _tex("t_" + name, im)

## Which of the exported prop pictures stands for each thing (and a second picture for variety).
const PROPMAP := {
	"tree": "oak", "fruit": "apple", "palm": "palm", "pine": "pine", "bush": "bush", "reeds": "reeds", "boulder": "boulder", "flower": "flower",
	"tall": "tallgrass", "oldlog": "log", "cactus": "cactus", "nestbox": "birdhouse", "sett": "sett", "rockpool": "tidepool", "seaweed": "kelp",
	"shells": "shell", "mush": "mushroom", "heather": "heather", "hazel": "bramble", "birch": "birch", "lily": "lily", "hut": "hut", "fire": "campfire",
	"sign": "sign", "stump": "stump",
}

# ---------------------------------------------------------------- icons
const IPAL := {
	"k": "#16161c", "w": "#ffffff", "c": "#3fc5e8", "C": "#a8f4ff", "b": "#2f7fcb", "B": "#8ec8f4",
	"y": "#ffd23f", "Y": "#fff3b0", "o": "#e59a1f", "r": "#e8453c", "R": "#ff9a8a", "g": "#4bb043", "G": "#9ae67a",
	"s": "#8a909a", "S": "#d0d6de", "n": "#8a5a2a", "N": "#c79a5a", "p": "#ff8ab0", "P": "#a878b8", "t": "#d8b878", "d": "#5a3a1a", "m": "#b03a3a", "e": "#4a4a52",
}

const IMAP := {
	"hand": [
		"...kk.kk..", "..kYYkYYk.", "..kYYkYYkk", ".kkYYYYYYk", "kYkYYYYYYk", "kYYYYYYYYk", ".kYYYYYYk.", "..kYYYYYk.", "...kYYYk..", "....kkk...",
	],
	"axe": [
		"..kkkk....", ".kSSSSk...", "kSSSSsskk.", "kSSSsskNk.", ".kSssskNk.", "..kkkkNk..", "....kNk...", "....kNk...", "....kNk...", "....kkk...",
	],
	"shovel": [
		"...kkk....", "..kNNNk...", "...kNk....", "...kNk....", "...kNk....", "..kkNkk...", ".kSSSSSk..", ".kSSsssk..", "..kSssk...", "...kkk....",
	],
	"bucket": [
		"..kkkkkk..", ".k......k.", ".k......k.", "kkkkkkkkkk", "kSSSSSSSsk", ".kSSSSSsk.", ".kSsssssk.", "..kSssssk.", "..kkkkkkk.",
	],
	"bucketfull": [
		"..kkkkkk..", ".k......k.", ".k......k.", "kkkkkkkkkk", "kBBBBBBBbk", ".kbbbbbbk.", ".kSsssssk.", "..kSssssk.", "..kkkkkkk.",
	],
	"fence": [
		"..kk..kk..", ".kNNk.kNNk", ".kNNkkkNNk", "kkNNkNkNNk", "kNNNNNNNNk", "kkNNkkkNNk", "kNNNNNNNNk", "kkNNkkkNNk", ".kNNk.kNNk", ".kkkk.kkkk",
	],
	"bag": [
		"...kkkk...", "..kddddk..", ".kkNNNNkk.", "kNNNNNNNNk", "kNNkyykNNk", "kNNNyyNNNk", "kNNNNNNNNk", ".kNNNNNNk.", "..kkkkkk..",
	],
	"map": [
		"kkkkkkkkkk", "kgGgkBBbbk", "kGggkBBBbk", "kgggkkBbbk", "kggkGGkbbk", "kgkGGGGkbk", "kgGGGkkkbk", "kkkkkkkkkk",
	],
	"list": [
		"kkkkkkkkk", "kwwwwwwwk", "kwkkwkkkk", "kwwwwwwwk", "kwkkwkkkk", "kwwwwwwwk", "kwkkwkkkk", "kwwwwwwwk", "kkkkkkkkk",
	],
	"wood": [
		"..kkkkkk..", ".kNNNNNNk.", "kNdddNNNNk", "kNdNdNNNNk", "kNdddNNNNk", ".kNNNNNNk.", "..kkkkkk..",
	],
	"drop": [
		"....k....", "...kBk...", "..kBBbk..", "..kBBbk..", ".kBBBbbk.", ".kBBbbbk.", ".kBbbbbk.", "..kbbbk..", "...kkk...",
	],
	"room": [
		"kk.....kk", "kYk...kYk", ".k.....k.", ".........", "....kk...", ".........", ".k.....k.", "kYk...kYk", "kk.....kk",
	],
	"pen": [
		"..k...k..", ".kNk.kNk.", ".kNkkkNk.", "kkNkNkNkk", "kNNNNNNNk", "kkNkNkNkk", ".kNkkkNk.", ".kNk.kNk.", "..k...k..",
	],
	"sapling": [
		"...kkk...", "..kGggk..", ".kGgggGk.", "..kgggk..", "...kdk...", "...kdk...", "..kkdkk..",
	],
	"rock": [
		"...kkkk...", "..kSSSsk..", ".kSSSssssk", "kSSSsssssk", "kSSssssssk", ".kkkkkkkk.",
	],
	"fruit": [
		"....kg....", "..kkkgkk..", ".krrrrrrk.", "krRRrrrrrk", "krRrrrrrrk", "krrrrrrrrk", ".krrrrrrk.", "..kkrrkk..", "....kk....",
	],
	"fish": [
		"..........", "...kkkk.kk", ".kbBBBbkbk", "kbBkBbbbbk", "kbBBBBbbbk", ".kbbbbbkbk", "...kkkk.kk",
	],
	"greens": [
		"..kk..kk..", ".kGGk.kGGk", "kGggGkGggGk", "kGgggGgggGk", ".kggggggk.", "..kkgggk..", "....kdk...", "....kdk...",
	],
	"meat": [
		"..kkkkk...", ".kmmmmmk..", "kmRRmmmmk.", "kmRmmmmmk.", "kmmmmmmk..", ".kmmmkk...", "..kkkSSk..", ".....kSSk.", "......kk..",
	],
	"shrimp": [
		"...kkkk...", "..kppppk..", ".kpRppppk.", "kppkpppk..", "kpp.kppk..", ".kpppppk..", "..kkkkk...",
	],
	"bugs": [
		"k..kkkk..k", ".kkGGGGkk.", "..kGgggGk.", "kkkGkkgGkk", "..kGgggGk.", "kkkGgggGkk", "k..kkkk..k",
	],
	"seeds": [
		"..........", ".kk..kk...", "kttk.ktk.k", ".kk..kk.kt", "..kk....kk", ".kttk.kk..", "..kk.kttk.", ".....kkk..",
	],
	"nuts": [
		"...kddk...", "..kddddk..", ".kNNNNNNk.", "kNtNNNNNNk", "kNtNNNNNNk", ".kNNNNNNk.", "..kkNNkk..", "....kk....",
	],
	"nectar": [
		"..kk.kk...", ".kppkppk..", ".kpyyppk..", "..kkyykk..", "...kGGk...", "...kgk....", "..kgGk....",
	],
	"tick": [
		"......kk", ".....kGk", "kk..kGk.", "kGkkGk..", ".kGGk...", "..kk....",
	],
	"zzz": [
		"kkkk.....", "..k......", ".k..kkk..", "kkkk..k..", "....kkk..",
	],
	"paw": [
		".kk..kk..", "kNNk.kNNk", ".kk.kk.kk", "..kNNNNk.", ".kNNNNNNk", ".kNNkkNNk", "..kk..kk.",
	],
}

static func icon(name: String) -> ImageTexture:
	var key := "i_" + name
	if _c.has(key): return _c[key]
	var rows: Array = IMAP[name]
	var w := 0
	for r in rows: w = maxi(w, (r as String).length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if IPAL.has(ch): img.set_pixel(x, y, Color(IPAL[ch]))
	var t := ImageTexture.create_from_image(img)
	_c[key] = t
	return t

static func block_icon(g: int) -> ImageTexture:
	var key := "blk%d" % g
	if _c.has(key): return _c[key]
	var base := tile_color(g)
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 0, 12, 12), Color("#16161c"))
	img.fill_rect(Rect2i(1, 1, 10, 10), base)
	img.fill_rect(Rect2i(1, 1, 10, 2), base.lightened(0.3))
	img.fill_rect(Rect2i(1, 9, 10, 2), base.darkened(0.25))
	img.fill_rect(Rect2i(9, 3, 2, 6), base.darkened(0.12))
	for i in 5: img.set_pixel(2 + int(SD.hash2(i, g, 2) * 7.0), 4 + int(SD.hash2(i, g, 4) * 4.0), base.darkened(0.2))
	return _tex(key, img) if false else _store(key, img)

static func _store(key: String, img: Image) -> ImageTexture:
	var t := ImageTexture.create_from_image(img)
	_c[key] = t
	return t

## A picture cropped tight from an image, shrunk by half if big.
static func _crop(img: Image, maxs: int) -> ImageTexture:
	var r := img.get_used_rect()
	if r.size.x <= 0: return ImageTexture.create_from_image(img)
	var c := img.get_region(r)
	while c.get_width() > maxs or c.get_height() > maxs:
		c.resize(maxi(1, c.get_width() / 2), maxi(1, c.get_height() / 2), Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(c)

static func prop_img(name: String, v: int = 0) -> Image:
	var at: AtlasTexture = Data.prop(name, v)
	return at.get_image() if at else Image.create(8, 8, false, Image.FORMAT_RGBA8)

## The small picture for anything you can hold, hold in a recipe, or need in a pen.
static func item_icon(k: String) -> Texture2D:
	var key := "ic_" + k
	if _c.has(key): return _c[key]
	var t: Texture2D = null
	var gid := -1
	if k.begins_with("b_"): gid = int(SD.GNAMES.get(k.substr(2), 0))
	if gid >= 0: t = block_icon(gid)
	elif IMAP.has(k): t = icon(k)
	else:
		match k:
			"fence": t = _crop(fence(12).get_image(), 20)
			"gate": t = _crop(gate(true).get_image(), 20)
			"sign": t = _crop(prop_img("sign"), 20)
			"bowl": t = _crop(thing("bowl").get_image(), 20)
			"trough": t = _crop(thing("trough").get_image(), 20)
			"troughf": t = _crop(thing("troughf").get_image(), 20)
			"shelter", "logpile", "bughotel", "lantern", "bench", "flag", "ball", "cave": t = _crop(thing(k).get_image(), 20)
			"nestbox": t = _crop(prop_img("birdhouse"), 20)
			"sett": t = _crop(prop_img("sett"), 20)
			"rockpool": t = _crop(prop_img("tidepool"), 20)
			"sapling": t = _crop(thing("sap").get_image(), 20)
			"fruitsap": t = _crop(thing("sapf").get_image(), 20)
			"palmsap": t = _crop(thing("sapp").get_image(), 20)
			"bush": t = _crop(prop_img("bush"), 20)
			"reeds": t = _crop(prop_img("reeds"), 20)
			"boulder": t = _crop(prop_img("boulder"), 20)
			"flower": t = _crop(prop_img("flower"), 20)
			"tallgrass": t = _crop(prop_img("tallgrass"), 20)
			"mushroom": t = _crop(prop_img("mushroom"), 20)
			"heather": t = _crop(prop_img("heather"), 20)
			"lily": t = _crop(prop_img("lily"), 20)
			"shells": t = _crop(prop_img("shell"), 20)
			"tree": t = _crop(prop_img("oak"), 20)
			"pine": t = _crop(prop_img("pine"), 20)
			"fruit_tree": t = _crop(prop_img("apple"), 20)
			_: t = icon("rock")
	_c[key] = t
	return t

## The picture for a thing in the world map (obj name), used in pen checklists.
static func obj_icon(o: String) -> Texture2D:
	match o:
		"tree", "sap": return item_icon("tree") if o == "tree" else item_icon("sapling")
		"fruit", "sapf": return item_icon("fruit_tree") if o == "fruit" else item_icon("fruitsap")
		"palm", "sapp": return _crop(prop_img("palm"), 20) if o == "palm" else item_icon("palmsap")
		"pine": return item_icon("pine")
		"birch": return _crop(prop_img("birch"), 20)
		"hazel": return item_icon("bush")
		"tall": return item_icon("tallgrass")
		"mush": return item_icon("mushroom")
		"logpile": return item_icon("logpile")
		"rockpool": return item_icon("rockpool")
		"bowl": return item_icon("bowl")
		_: return item_icon(o)

## A tiny picture of a baby animal for the sign.
static func baby_small(an: String) -> Texture2D:
	var key := "bs_" + an
	if _c.has(key): return _c[key]
	var img: Image = Data.animal(an, true, 0).get_image()
	var t := _crop(img, 14)
	_c[key] = t
	return t
