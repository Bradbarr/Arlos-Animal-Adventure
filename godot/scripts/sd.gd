class_name SD
extends RefCounted
## Sanctuary rules and constants: tiles, things, recipes, what each animal needs.
## The numbers come from the original game (exported to data/sanct.json).

const TS := 16
const N := 80
const CX := 40.0          # island centre
const CY := 40.0
const BX := 40.0          # building meadow centre
const BY := 43.0
const BR := 15.5          # building meadow radius

const G_GRASS := 0
const G_DRY := 1
const G_SNOW := 2
const G_SAND := 3
const G_MUD := 4
const G_ROCK := 5
const G_VOLC := 6
const G_MOSS := 7
const G_WATER := 8
const G_PIT := 9
const G_LEAF := 11
const G_HEATH := 12
const G_REDSAND := 14
const GNAMES := {"grass": 0, "dry": 1, "snow": 2, "sand": 3, "mud": 4, "rock": 5, "volc": 6, "moss": 7, "water": 8, "pit": 9, "leaf": 11, "heath": 12, "redsand": 14}

const ONAMES := ["none", "tree", "fruit", "palm", "pine", "sap", "sapf", "sapp", "bush", "reeds", "boulder", "flower", "tall", "oldlog", "cactus", "fence", "gate", "sign", "trough", "troughf", "bowl", "bowlf", "shelter", "logpile", "hut", "stump", "fire", "block", "boat", "lantern", "bench", "flag", "ball", "lily", "cave", "sett", "nestbox", "bughotel", "rockpool", "seaweed", "mush", "shells", "store", "jobs", "birch", "hazel", "heather"]

const SOLID_NAMES := ["tree", "fruit", "palm", "pine", "bush", "reeds", "boulder", "oldlog", "cactus", "fence", "sign", "trough", "troughf", "bowl", "bowlf", "shelter", "logpile", "hut", "fire", "lantern", "bench", "flag", "cave", "sett", "nestbox", "bughotel", "birch", "hazel"]
const DECOR_NAMES := ["flower", "lantern", "bench", "flag", "ball", "lily", "mush", "shells", "seaweed", "heather"]
const DEN_NAMES := ["cave", "sett", "nestbox", "logpile", "shelter"]

const TOOLS := ["hands", "axe", "shovel", "bucket", "fence", "item"]

## Things you can hold. Order is the order in the bag.
const BAG_ORDER := ["wood", "fence", "gate", "sign", "bowl", "trough", "shelter", "logpile", "nestbox", "bughotel", "sett", "cave", "rockpool",
	"lantern", "bench", "flag", "ball", "sapling", "fruitsap", "palmsap", "bush", "reeds", "boulder", "flower", "tallgrass", "mushroom", "heather", "lily", "shells",
	"b_grass", "b_dry", "b_snow", "b_sand", "b_mud", "b_rock", "b_volc", "b_moss", "b_leaf", "b_heath", "b_redsand",
	"fruit", "fish", "greens", "meat", "shrimp", "bugs", "seeds", "nuts", "nectar"]

static var J: Dictionary = {}
static var _solid := {}
static var _decor := {}
static var _den := {}

static func data() -> Dictionary:
	if J.is_empty():
		J = JSON.parse_string(FileAccess.open("res://data/sanct.json", FileAccess.READ).get_as_text())
		for n in SOLID_NAMES: _solid[ONAMES.find(n)] = true
		for n in DECOR_NAMES: _decor[ONAMES.find(n)] = true
		for n in DEN_NAMES: _den[ONAMES.find(n)] = true
	return J

static func o(name: String) -> int: return ONAMES.find(name)
static func is_solid(ob: int) -> bool: return _solid.has(ob)
static func is_decor(ob: int) -> bool: return _decor.has(ob)
static func is_den(ob: int) -> bool: return _den.has(ob)

## The animals you can build for. (The big shark pen is left out.)
static func animals() -> Array:
	var a: Array = []
	for id in data().aids:
		if id != "shark": a.append(id)
	return a

static func item_name(k: String) -> String:
	if k == "wood": return "Wood"
	var d: Dictionary = data().items
	return str(d[k].n) if d.has(k) else k

static func is_food(k: String) -> bool:
	return data().foods.has(k)

static func recipe(k: String):
	var r: Dictionary = data().rec
	return r.get(k)

## Places on the island, from the compass sector outside the meadow.
const ZONE_NAMES := {
	"meadow": "Meadow", "mountain": "Mountains", "snow": "Snow", "volcano": "Volcano", "desert": "Desert", "savanna": "Savanna",
	"marsh": "Marsh", "jungle": "Jungle", "wildwood": "Wild Wood", "moor": "Moor", "beach": "Beach", "sea": "Sea",
}
const ZONE_AMB := {
	"meadow": "amb_quiet", "mountain": "amb_wind", "snow": "amb_wind", "volcano": "amb_wind", "desert": "amb_wind", "savanna": "amb_quiet",
	"marsh": "amb_sea", "jungle": "amb_jungle", "wildwood": "amb_quiet", "moor": "amb_wind", "beach": "amb_sea", "sea": "amb_sea",
}

static func hash2(x: int, y: int, s: int = 0) -> float:
	var v := sin(float(x) * 12.9898 + float(y) * 78.233 + float(s) * 37.719) * 43758.5453
	return v - floorf(v)

static func vnoise(x: float, y: float, sc: float, s: int = 0) -> float:
	var X := floori(x / sc); var Y := floori(y / sc)
	var fx := x / sc - X; var fy := y / sc - Y
	fx = fx * fx * (3.0 - 2.0 * fx); fy = fy * fy * (3.0 - 2.0 * fy)
	var a := hash2(X, Y, s); var b := hash2(X + 1, Y, s); var c := hash2(X, Y + 1, s); var d := hash2(X + 1, Y + 1, s)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

static func in_build(x: int, y: int) -> bool:
	return Vector2(x + 0.5 - BX, y + 0.5 - BY).length() < BR

## Which place is this tile in?
static func zone_at(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= N or y >= N: return "sea"
	var dx := x + 0.5 - CX; var dy := y + 0.5 - CY
	var d := sqrt(dx * dx + dy * dy)
	var r := island_r(x, y)
	if d >= r: return "sea"
	if d >= r - 4.0: return "beach"
	if in_build(x, y): return "meadow"
	var a := rad_to_deg(atan2(dy, dx)) + 90.0 + (vnoise(x, y, 9.0, 3) - 0.5) * 26.0   # 0 = north, clockwise
	a = fposmod(a + 22.5, 360.0)
	var k := int(a / 45.0)
	return ["mountain", "snow", "volcano", "desert", "savanna", "marsh", "jungle", "wildwood"][k]

static func island_r(x: int, y: int) -> float:
	return 33.0 + (vnoise(x, y, 11.0, 5) - 0.5) * 7.0 + (vnoise(x, y, 4.0, 8) - 0.5) * 2.0
