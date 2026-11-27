extends Node
## Loads the exported game data (animals, landscapes, questions) and the sprite sheets,
## and keeps the player's save. Everything else asks this autoload for art and facts.

const TS := 16
var edition: Dictionary = {}
var animals: Dictionary = {}
var biomes: Dictionary = {}
var chapters: Dictionary = {}
var bank: Array = []
var qbank: Array = []        # the question bank (data/questions.json)
var ids: Array = []          # animal ids in sprite-sheet order
var prop_names: Array = []
var prop_h: Dictionary = {}
var baby_h: Dictionary = {}
var tile_keys: Array = []
var save: Dictionary = {}
var read_aloud := true
var _tex := {}
var _cache := {}

func _ready() -> void:
	var f := FileAccess.open("res://data/game.json", FileAccess.READ)
	var J: Dictionary = JSON.parse_string(f.get_as_text())
	animals = J.animals; biomes = J.biomes; chapters = J.chapters; bank = J.bank
	qbank = JSON.parse_string(FileAccess.open("res://data/questions.json", FileAccess.READ).get_as_text())
	ids = J.animalSheet.ids; prop_names = J.props; prop_h = J.propH; baby_h = J.BABY_H; tile_keys = J.tileKeys
	var ef := FileAccess.open("res://edition.json", FileAccess.READ)
	edition = JSON.parse_string(ef.get_as_text())
	_tex.animals = load("res://assets/animals.png")
	_tex.ranger = load(edition.ranger)
	_tex.props = load("res://assets/props.png")
	_tex.tiles = load("res://assets/tiles.png")
	_setup_input()
	load_save()

# ---------- sprites ----------
func _atlas(sheet: String, r: Rect2) -> AtlasTexture:
	var k := "%s%s" % [sheet, r]
	if _cache.has(k): return _cache[k]
	var a := AtlasTexture.new(); a.atlas = _tex[sheet]; a.region = r; _cache[k] = a
	return a

## One frame of an animal: frames 0-1 stand and blink, 2-3 walk. Origin is the feet, at (36, 54).
func animal(id: String, baby: bool, f: int = 0) -> AtlasTexture:
	var i := ids.find(id) * 8 + (4 if baby else 0) + f
	return _atlas("animals", Rect2((i % 8) * 72, (i / 8) * 60, 72, 60))

const ANIMAL_ORIGIN := Vector2(36, 54)

## Ranger frames: idle, walk1-4, air, search, cheer1, cheer2, use, front, back. Origin is the feet, at (20, 40).
func ranger(i: int) -> AtlasTexture:
	return _atlas("ranger", Rect2((i % 6) * 40, (i / 6) * 44, 40, 44))

const RANGER_ORIGIN := Vector2(20, 40)

func prop(name: String, v: int = 0) -> AtlasTexture:
	var i := prop_names.find(name)
	if i < 0: return null
	i = i * 2 + v
	return _atlas("props", Rect2((i % 10) * 96, (i / 10) * 96, 96, 96))

const PROP_ORIGIN := Vector2(48, 90)

func tile_side(biome: String) -> AtlasTexture:
	var B: Dictionary = biomes[biome]
	var k := tile_keys.find("%s/%s" % [B.top, B.under]) * 2
	return _atlas("tiles", Rect2((k % 8) * 16, (k / 8) * 32, 16, 16))

func tile_under(biome: String) -> AtlasTexture:
	var B: Dictionary = biomes[biome]
	var k := tile_keys.find("%s/%s" % [B.top, B.under]) * 2 + 1
	return _atlas("tiles", Rect2((k % 8) * 16, (k / 8) * 32, 16, 16))

# ---------- questions ----------
## How hard the questions are, from 1 (just turned 6) to 10 (about 10 years old).
## It rises every three babies rescued, so it grows with the player whichever chapter they pick.
func tier() -> int:
	var done := 0
	for ch in save.get("trails", {}):
		var tr: Dictionary = save.trails[ch]
		for b in tr.get("levels", {}):
			if tr.levels[b].get("status", "") == "safe": done += 1
	var start := int(edition.get("quiz_level", 0)) * 3
	return clampi(1 + start + done / 3, 1, 10)

## Pick n questions nobody has seen yet. Kinds take turns (maths, words, world); with an animal
## given, the first is about that animal if there's an unseen one. Each question is remembered in
## the save so it never comes up again until every question of that kind and level has been used.
func questions(n: int, rng: RandomNumberGenerator, an: String = "") -> Array:
	if not save.has("used"): save.used = {}
	var used: Dictionary = save.used
	var t := tier()
	var out: Array = []
	if an != "":
		var mine := qbank.filter(func(q): return q.kind == "animal" and q.an == an and not used.has(q.id))
		if not mine.is_empty() and n > 1:
			out.append(mine[rng.randi() % mine.size()])
	var kinds := ["maths", "words", "world"]
	var k0: int = int(save.get("kind_turn", 0))
	var i := 0
	while out.size() < n:
		var kind: String = kinds[(k0 + i) % kinds.size()]
		i += 1
		var p: Array = []
		# this level first, then easier, then a step harder
		for dt in [0, -1, 1, -2, 2, -3]:
			var tt: int = t + int(dt)
			if tt < 1 or tt > 10: continue
			p = qbank.filter(func(q): return q.kind == kind and int(q.tier) == tt and not used.has(q.id) and not out.has(q))
			if not p.is_empty(): break
		if p.is_empty():
			# everything nearby has been asked: start this kind and level fresh
			for q in qbank:
				if q.kind == kind and int(q.tier) == t: used.erase(q.id)
			p = qbank.filter(func(q): return q.kind == kind and int(q.tier) == t and not out.has(q))
		if p.is_empty(): continue
		out.append(p[rng.randi() % p.size()])
	save.kind_turn = (k0 + i) % kinds.size()
	for q in out: used[q.id] = true
	write_save()
	return out

## Reading aloud. Picks the clearest, most natural English voice the device has (UK first),
## speaks a touch slower than normal at full volume, and dips the music while it talks.
const _GOOD_VOICES := ["natural", "neural", "online", "libby", "sonia", "maisie", "ryan", "google uk english female",
	"google uk english male", "serena", "kate", "martha", "stephanie", "samantha", "karen", "moira", "tessa", "hazel", "susan", "google us english"]
const _BAD_VOICES := ["espeak", "compact", "fred", "albert", "bad news", "bahh", "bells", "boing", "bubbles", "cellos",
	"wobble", "zarvox", "trinoids", "whisper", "jester", "organ", "superstar", "junior", "ralph", "grandpa", "grandma", "eddy", "flo", "reed", "rocko", "sandy", "shelley"]
var _voice_id := ""
var welsh_voice := true      # use Aled, the Welsh voice, when the device has him

func _voice_score(name: String, lang: String) -> int:
	var n := name.to_lower(); var l := lang.to_lower().replace("_", "-")
	if welsh_voice and n.contains("aled"): return 20000
	if welsh_voice and (l.begins_with("cy") or n.contains("welsh")): return 10000
	if not l.begins_with("en"): return -1000
	var s := 0
	if l.begins_with("en-gb"): s += 30
	elif l.begins_with("en-us") or l.begins_with("en-ie") or l.begins_with("en-au"): s += 15
	for i in _GOOD_VOICES.size():
		if n.contains(_GOOD_VOICES[i]): s += 60 - i
	for b in _BAD_VOICES:
		if n.contains(b): s -= 200
	return s

func _pick_voice() -> String:
	if _voice_id != "": return _voice_id
	var best := -9999
	for v in DisplayServer.tts_get_voices():
		var sc := _voice_score(str(v.get("name", "")), str(v.get("language", "")))
		if sc > best: best = sc; _voice_id = str(v.get("id", ""))
	return _voice_id

func speak(text: String, force: bool = false) -> void:
	if (not read_aloud and not force) or text == "": return
	Sfx.duck(1.2 + text.length() * 0.075)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(_WEB_SPEAK % [JSON.stringify(text), "true" if welsh_voice else "false"], true)
		return
	if not (OS.has_feature("windows") or OS.has_feature("macos") or OS.has_feature("android") or OS.has_feature("ios")): return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return
	var id := _pick_voice()
	if id == "": return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, id, 100, 1.0 if welsh_voice else 1.05, 0.88 if welsh_voice else 0.92)

## On the web we talk to the browser's speech engine directly for the best voice choice.
const _WEB_SPEAK := """(function(t,w){var S=window.speechSynthesis;if(!S)return;
var good=["natural","neural","online","libby","sonia","maisie","ryan","google uk english female","google uk english male","serena","kate","martha","stephanie","samantha","karen","moira","tessa","hazel","susan","google us english"];
function score(v){var n=v.name.toLowerCase(),l=(v.lang||'').toLowerCase().replace('_','-');if(w&&/aled/.test(n))return 2e4+(/natural|online|neural/.test(n)?50:0);if(w&&(l.indexOf('cy')===0||/welsh/.test(n)))return 1e4;if(l.indexOf('en')!==0)return -1e3;
var s=l.indexOf('en-gb')===0?30:(/^en-(us|ie|au)/.test(l)?15:0);for(var i=0;i<good.length;i++)if(n.indexOf(good[i])>=0)s+=60-i;
if(/espeak|compact|fred|albert|zarvox|whisper|bells|boing|bubbles|cellos|organ|trinoids|jester|junior|ralph|grand/.test(n))s-=200;if(!v.localService)s+=5;return s;}
function go(){var vs=S.getVoices();var best=null,b=-1e9;for(var i=0;i<vs.length;i++){var c=score(vs[i]);if(c>b){b=c;best=vs[i];}}
S.cancel();var u=new SpeechSynthesisUtterance(t);if(best){u.voice=best;u.lang=best.lang;}u.rate=w?0.86:0.9;u.pitch=w?1.0:1.05;u.volume=1;S.speak(u);}
if(S.getVoices().length)go();else{S.onvoiceschanged=function(){S.onvoiceschanged=null;go();};setTimeout(go,400);}})(%s,%s)"""

# ---------- save ----------
func save_path() -> String: return "user://%s.json" % edition.save_name

func load_save() -> void:
	save = {"rescued": [], "gems": 0, "trails": {}, "read": true}
	if FileAccess.file_exists(save_path()):
		var f := FileAccess.open(save_path(), FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary: save = d
	read_aloud = save.get("read", edition.get("read_default", true))
	welsh_voice = save.get("welsh", true)

func write_save() -> void:
	save.read = read_aloud; save.welsh = welsh_voice
	var f := FileAccess.open(save_path(), FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(save))

# ---------- controls: keyboard, controller and touch all feed the same actions ----------
func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new(); e.physical_keycode = code; return e

func _btn(i: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new(); e.button_index = i; return e

func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; return e

func _setup_input() -> void:
	var map := {
		"left": [_key(KEY_LEFT), _key(KEY_A), _btn(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)],
		"right": [_key(KEY_RIGHT), _key(KEY_D), _btn(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)],
		"jump": [_key(KEY_SPACE), _key(KEY_UP), _key(KEY_W), _btn(JOY_BUTTON_A)],
		"search": [_key(KEY_E), _key(KEY_ENTER), _btn(JOY_BUTTON_X)],
		"hint": [_key(KEY_H), _btn(JOY_BUTTON_Y)],
		"pause": [_key(KEY_ESCAPE), _key(KEY_P), _btn(JOY_BUTTON_START)],
	}
	for a in map:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.4)
		for e in map[a]: InputMap.action_add_event(a, e)

func set_welsh(on: bool) -> void:
	welsh_voice = on; _voice_id = ""; write_save()
