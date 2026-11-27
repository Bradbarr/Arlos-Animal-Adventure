class_name Icons
extends RefCounted
## Little pixel icons used instead of words: treasure, hints, hearts, stars, speaker, lock, tent,
## paw prints and a tick. Each is drawn from a tiny text map and cached as a texture.

const PAL := {
	"k": "#16161c", "w": "#ffffff", "c": "#3fc5e8", "C": "#a8f4ff", "b": "#1f7fa8",
	"y": "#ffd23f", "Y": "#fff3b0", "o": "#e59a1f", "r": "#ff5a7a", "R": "#ffb0c4",
	"g": "#4bb043", "G": "#9ae67a", "s": "#9aa0aa", "S": "#d8dce4", "n": "#8a5a2a", "N": "#c79a5a",
	"e": "#5a5a62",
}

const MAPS := {
	"gem": [
		"..kkkk..",
		".kCCcck.",
		"kCCcccbk",
		"kcccccbk",
		".kccbbk.",
		"..kcbk..",
		"...kk...",
	],
	"bulb": [
		".kkkk.",
		"kYyyyk",
		"kYyyyk",
		"kyyyok",
		".kyok.",
		"..kk..",
		".kssk.",
		".kSSk.",
		"..kk..",
	],
	"bulb_off": [
		".kkkk.",
		"keeeek",
		"keeeek",
		"keeeek",
		".keek.",
		"..kk..",
		".kssk.",
		".kSSk.",
		"..kk..",
	],
	"heart": [
		".kk.kk.",
		"kRrkrrk",
		"krrrrrk",
		".krrrk.",
		"..krk..",
		"...k...",
	],
	"star": [
		"....k....",
		"...kyk...",
		"kkkkYykkk",
		"kYyyyyyok",
		".kyyyyok.",
		"..kyyyk..",
		".kyokoyk.",
		".kok.kok.",
		".kk...kk.",
	],
	"star_off": [
		"....k....",
		"...kek...",
		"kkkkeekkk",
		"keeeeeeek",
		".keeeeek.",
		"..keeek..",
		".keekeek.",
		".kek.kek.",
		".kk...kk.",
	],
	"speaker": [
		"....k...",
		"...kk.k.",
		"kkkwk..k",
		"kwwwk.k.",
		"kwwwk.k.",
		"kkkwk..k",
		"...kk.k.",
		"....k...",
	],
	"lock": [
		".kkkk.",
		"k....k",
		"k....k",
		"kkkkkk",
		"kyyyyk",
		"kyykyk",
		"kyyyyk",
		"kkkkkk",
	],
	"tent": [
		"......kGg....",
		"......kgk....",
		"......k......",
		".....kok.....",
		"....koYok....",
		"...kooYook...",
		"..koookoook..",
		".kooookkoook.",
		"kooookkkoooyk",
		"kkkkkkkkkkkkk",
	],
	"paw": [
		".k.k.",
		"kNkNk",
		".k.k.",
		".kkk.",
		"kNNNk",
		"kNNNk",
		".kkk.",
	],
	"tick": [
		"......kk",
		".....kgk",
		"kk..kgk.",
		"kgkkgk..",
		".kggk...",
		"..kk....",
	],
	"pause": [
		"kkk.kkk",
		"kwk.kwk",
		"kwk.kwk",
		"kwk.kwk",
		"kwk.kwk",
		"kwk.kwk",
		"kkk.kkk",
	],
	"dot": [".kk.", "kwwk", "kwwk", ".kk."],
	"dot_on": [".kk.", "kyyk", "kyyk", ".kk."],
	"dot_done": [".kk.", "kggk", "kggk", ".kk."],
	"cross": [
		"kk...kk",
		"krk.krk",
		".krkrk.",
		"..krk..",
		".krkrk.",
		"krk.krk",
		"kk...kk",
	],
}

static var _cache := {}

static func tex(name: String) -> ImageTexture:
	if _cache.has(name): return _cache[name]
	var rows: Array = MAPS[name]
	var w := 0
	for r in rows: w = maxi(w, (r as String).length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if PAL.has(ch): img.set_pixel(x, y, Color(PAL[ch]))
	var t := ImageTexture.create_from_image(img)
	_cache[name] = t
	return t

## A tight crop of the baby animal sprite, for the HUD and cards.
static func baby(an: String) -> Texture2D:
	var key := "baby:" + an
	if _cache.has(key): return _cache[key]
	var src: AtlasTexture = Data.animal(an, true, 0)
	var img := src.get_image()
	var used := img.get_used_rect()
	var at := AtlasTexture.new(); at.atlas = src.atlas
	at.region = Rect2(src.region.position + Vector2(used.position), Vector2(used.size))
	_cache[key] = at
	return at

## The same baby as a dark silhouette (before it is found).
static func baby_shadow(an: String) -> Texture2D:
	var key := "babysh:" + an
	if _cache.has(key): return _cache[key]
	var src: AtlasTexture = Data.animal(an, true, 0)
	var img := src.get_image()
	img = img.get_region(img.get_used_rect())
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.1: img.set_pixel(x, y, Color(0.55, 0.6, 0.72, 0.85))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
