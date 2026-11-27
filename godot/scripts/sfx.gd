extends Node
## Sound: soft effects, calm music and gentle nature ambience. All audio is pre-rendered by
## tools/make_audio.py into assets/audio. Music and ambience fade in and out and dip while the
## game is reading aloud, so the voice is easy to hear.

const MUSIC_DB := -15.0
const AMB_DB := -13.0
const DUCK_DB := -11.0

var _cache := {}
var _players: Array = []
var _next := 0
var muted := false:
	set(v):
		muted = v
		AudioServer.set_bus_mute(0, v)
var _music: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _music_name := ""
var _amb_name := ""
var _duck_t := 0.0
var _duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new(); add_child(p); _players.append(p)
	_music = AudioStreamPlayer.new(); add_child(_music); _music.volume_db = -60.0
	_amb = AudioStreamPlayer.new(); add_child(_amb); _amb.volume_db = -60.0

func _stream(name: String) -> AudioStream:
	if _cache.has(name): return _cache[name]
	var s: AudioStream = null
	for ext in [".wav", ".ogg"]:
		var path := "res://assets/audio/%s%s" % [name, ext]
		if ResourceLoader.exists(path): s = load(path); break
	_cache[name] = s
	return s

## Play a short sound. pitch and vol let callers add gentle variety.
func play(name: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	var s := _stream(name)
	if s == null: return
	var p: AudioStreamPlayer = _players[_next]; _next = (_next + 1) % _players.size()
	p.stream = s; p.pitch_scale = pitch; p.volume_db = linear_to_db(maxf(vol, 0.001)); p.play()

func _fade_to(p: AudioStreamPlayer, name: String, target_db: float, cur: String) -> String:
	if name == cur: return cur
	var tw := create_tween()
	if p.playing:
		tw.tween_property(p, "volume_db", -60.0, 0.8)
	tw.tween_callback(func():
		p.stop()
		if name == "": return
		var s := _stream(name)
		if s == null: return
		if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = true
		p.stream = s; p.volume_db = -60.0; p.play())
	if name != "":
		tw.tween_property(p, "volume_db", target_db, 1.6)
	return name

func music(name: String) -> void:
	_music_name = _fade_to(_music, name, MUSIC_DB, _music_name)

func ambience(name: String) -> void:
	_amb_name = _fade_to(_amb, name, AMB_DB, _amb_name)

## Lower the music while a line is read aloud.
func duck(secs: float) -> void:
	_duck_t = maxf(_duck_t, secs)

func _process(dt: float) -> void:
	_duck_t = maxf(0.0, _duck_t - dt)
	var target := DUCK_DB if _duck_t > 0.0 else 0.0
	var prev := _duck
	_duck = move_toward(_duck, target, dt * (30.0 if target < _duck else 8.0))
	var d := _duck - prev
	if d != 0.0:
		if _music.playing and not _is_tweening(_music): _music.volume_db = MUSIC_DB + _duck
		if _amb.playing and not _is_tweening(_amb): _amb.volume_db = AMB_DB + _duck * 0.6

func _is_tweening(p: AudioStreamPlayer) -> bool:
	return p.volume_db < (MUSIC_DB if p == _music else AMB_DB) + DUCK_DB - 1.0
