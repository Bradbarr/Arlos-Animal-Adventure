extends Node
## Title screen, chapter choice, and running one landscape after another.

var level: Level
var sanct: Sanct
var menu: CanvasLayer
var _parade: Array = []
var _t := 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#10131c"))
	show_title()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="):
			var b := Node.new(); b.set_script(load("res://tests/%s.gd" % a.substr(6))); b.set("main", self); add_child(b)

func _clear() -> void:
	if sanct: sanct.queue_free(); sanct = null
	if level: level.queue_free(); level = null
	if menu: menu.queue_free(); menu = null
	_parade.clear()

# ---------- title ----------
func show_title() -> void:
	_clear()
	menu = CanvasLayer.new(); add_child(menu)
	Sfx.music("music_title"); Sfx.ambience("amb_quiet")
	var sky := Node2D.new(); sky.set_script(load("res://scripts/title_bg.gd")); sky.main = self; menu.add_child(sky)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); menu.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); c.add_child(v)
	var ttl := UI.outlined(UI.label(Data.edition.title.to_upper(), 18, Color("#ffe27a")), Color.BLACK, 6); v.add_child(ttl)
	v.add_child(UI.outlined(UI.label("Find the lost baby animals and get them home safe.", 9, Color.WHITE)))
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 3); v.add_child(gap)
	var first: Button = null
	for ch in ["1", "2", "3"]:
		var C: Dictionary = Data.chapters[ch]
		var tr = Data.save.trails.get(ch)
		var done := 0
		if tr: for k in tr.levels: if tr.levels[k].get("status", "") == "safe": done += 1
		var b := UI.button("Chapter %s: %s%s" % [ch, C.name, ("   (%d / 10 saved)" % done) if tr else ""], 250, 22)
		b.pressed.connect(func(): Sfx.play("click"); start_chapter(ch))
		var bc := CenterContainer.new(); bc.add_child(b); v.add_child(bc)
		if first == null: first = b
	var sb := UI.button("Animal Sanctuary", 250, 22)
	sb.icon = Icons.tex("paw"); sb.pressed.connect(func(): Sfx.play("click"); start_sanct())
	var sbc := CenterContainer.new(); sbc.add_child(sb); v.add_child(sbc)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 6); v.add_child(row)
	var ra := UI.button("Read: %s" % ("ON" if Data.read_aloud else "OFF"), 64, 20)
	ra.pressed.connect(func(): Data.read_aloud = not Data.read_aloud; ra.text = "Read: %s" % ("ON" if Data.read_aloud else "OFF"); Data.write_save()); row.add_child(ra)
	var vw := UI.button("Voice: %s" % ("Aled" if Data.welsh_voice else "Clear"), 80, 20)
	vw.pressed.connect(func(): Data.set_welsh(not Data.welsh_voice); vw.text = "Voice: %s" % ("Aled" if Data.welsh_voice else "Clear"); Data.speak("Hello! Let's find the baby animals.", true)); row.add_child(vw)
	var fs := UI.button("Full screen", 70, 20)
	fs.pressed.connect(func():
		var m := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if m == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)); row.add_child(fs)
	var sn := UI.button("Sound: %s" % ("OFF" if Sfx.muted else "ON"), 64, 20)
	sn.pressed.connect(func(): Sfx.muted = not Sfx.muted; sn.text = "Sound: %s" % ("OFF" if Sfx.muted else "ON")); row.add_child(sn)
	v.add_child(UI.outlined(UI.label("Rescued so far: %d of 30 animals" % Data.save.rescued.size(), 9, Color("#bff6ff"))))
	first.grab_focus()

# ---------- chapters and landscapes ----------
func start_chapter(ch: String) -> void:
	var tr = Data.save.trails.get(ch)
	if tr == null or tr.idx >= 10:
		var r := RandomNumberGenerator.new(); r.randomize()
		var order: Array = Data.chapters[ch].ids.duplicate(); WorldGen.shuffle(order, r)
		tr = {"order": order, "idx": 0, "seed": int(r.randi() % 100000000), "levels": {}}
		Data.save.trails[ch] = tr
	run_level(ch)

func run_level(ch: String) -> void:
	_clear()
	var tr: Dictionary = Data.save.trails[ch]
	var bid: String = tr.order[int(tr.idx)]
	if not tr.levels.has(bid): tr.levels[bid] = {}
	var lv := Level.new()
	lv.bid = bid; lv.seed = int(tr.seed) + int(tr.idx) * 977; lv.st = tr.levels[bid]
	lv.meta = {"idx": int(tr.idx), "total": 10, "ch": ch}
	lv.hud = Hud.new(); lv.add_child(lv.hud)
	lv.hud.pause_pressed.connect(lv.toggle_pause)
	lv.finished.connect(func(res: String):
		if res == "menu": Data.write_save(); show_title()
		else:
			tr.idx = int(tr.idx) + 1; Data.write_save()
			if int(tr.idx) >= 10: show_end(ch)
			else: run_level(ch))
	level = lv; add_child(lv)
	Data.write_save()

func start_sanct() -> void:
	_clear()
	var sc := Sanct.new()
	sc.finished.connect(func(_r: String): Data.write_save(); show_title())
	sanct = sc; add_child(sc)

func show_end(ch: String) -> void:
	_clear()
	menu = CanvasLayer.new(); add_child(menu)
	var bg := ColorRect.new(); bg.color = Color("#233a5a"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); menu.add_child(bg)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); menu.add_child(c)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); c.add_child(v)
	var tr: Dictionary = Data.save.trails[ch]
	var stars := 0
	for k in tr.levels: stars += int(tr.levels[k].get("stars", 0))
	v.add_child(UI.outlined(UI.label("CHAPTER COMPLETE!", 18, Color("#ffe27a")), Color.BLACK, 6))
	v.add_child(UI.outlined(UI.label("You rescued all ten babies in %s.\nStars earned: %d / 30" % [Data.chapters[ch].name, stars], 11, Color.WHITE)))
	var b := UI.button("Back to the menu", 150, 24); b.pressed.connect(func(): tr.idx = 10; show_title()); v.add_child(b)
	b.grab_focus(); Sfx.play("safe")
