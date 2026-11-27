class_name Quiz
extends CanvasLayer
## A question panel with as few words as possible: a picture at the top, the question, big
## answer buttons, progress dots and a speaker button to hear it again. A wrong answer greys
## out with a soft sound; a right one turns green with a tick, then moves on.

signal finished(misses: int)

var _qs: Array = []
var _i := 0
var misses := 0
var _locked := false
var _icon: Texture2D
var _caption := ""
var _panel: PanelContainer
var _q: Label
var _opts: BoxContainer
var _dots: HBoxContainer
var _mark: TextureRect
var _cur: Dictionary
const PRAISE := ["Brilliant!", "Wowzers!", "Da iawn!", "Super ranger!", "Yes!", "Amazing!", "Ace!", "Spot on!", "Ardderchog!", "Nailed it!"]

static func open(parent: Node, icon: Texture2D, qs: Array, caption: String = "") -> Quiz:
	var z := Quiz.new()
	z._icon = icon; z._caption = caption; z._qs = qs; z.layer = 30
	parent.add_child(z)
	return z

func _ready() -> void:
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.04, 0.08, 0.5); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c)
	_panel = UI.panel(); _panel.custom_minimum_size = Vector2(286, 0); c.add_child(_panel)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 6); _panel.add_child(vb)
	var head := HBoxContainer.new(); head.alignment = BoxContainer.ALIGNMENT_CENTER; head.add_theme_constant_override("separation", 4); vb.add_child(head)
	var ic := TextureRect.new(); ic.texture = _icon; ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; ic.custom_minimum_size = _icon.get_size() * 2.0
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; head.add_child(ic)
	if _caption != "":
		var cap := UI.label(_caption, 13, Color("#7a3a00")); cap.autowrap_mode = TextServer.AUTOWRAP_OFF; cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(cap)
	_q = UI.label("", 13); _q.custom_minimum_size = Vector2(262, 0); vb.add_child(_q)
	_opts = BoxContainer.new(); _opts.alignment = BoxContainer.ALIGNMENT_CENTER; _opts.add_theme_constant_override("separation", 8); vb.add_child(_opts)
	var foot := HBoxContainer.new(); foot.alignment = BoxContainer.ALIGNMENT_CENTER; foot.add_theme_constant_override("separation", 10); vb.add_child(foot)
	_dots = HBoxContainer.new(); _dots.add_theme_constant_override("separation", 3); _dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER; foot.add_child(_dots)
	_mark = TextureRect.new(); _mark.custom_minimum_size = Vector2(16, 12); _mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; foot.add_child(_mark)
	var say := Button.new(); say.icon = Icons.tex("speaker"); say.theme = UI.theme(); say.custom_minimum_size = Vector2(26, 18)
	say.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; say.focus_mode = Control.FOCUS_NONE
	say.pressed.connect(func(): Data.speak(_cur.say, true)); foot.add_child(say)
	_panel.scale = Vector2(0.9, 0.9); _panel.modulate.a = 0.0
	_panel.pivot_offset = Vector2(143, 50)
	var tw := create_tween().set_parallel(); tw.tween_property(_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(_panel, "modulate:a", 1.0, 0.2)
	Sfx.play("whoosh")
	_show()

func _show() -> void:
	_cur = _qs[_i]; _locked = false
	_q.text = _cur.q
	_mark.texture = null
	for ch in _dots.get_children(): ch.queue_free()
	if _qs.size() > 1:
		for k in _qs.size():
			var d := TextureRect.new(); d.texture = Icons.tex("dot_done" if k < _i else ("dot_on" if k == _i else "dot")); d.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _dots.add_child(d)
	for ch in _opts.get_children(): ch.queue_free()
	var first: Button = null
	var order: Array = _cur.opts.duplicate(); order.shuffle()
	var longest := 0
	for o in order: longest = maxi(longest, str(o.t).length())
	_opts.vertical = longest > 11
	_opts.add_theme_constant_override("separation", 4 if _opts.vertical else 8)
	for o in order:
		var b := UI.button(o.t, 250 if _opts.vertical else 74, 22 if _opts.vertical else 30)
		b.add_theme_font_size_override("font_size", 12 if _opts.vertical else 13)
		if _opts.vertical: b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_pick.bind(b, o))
		_opts.add_child(b)
		if first == null: first = b
	first.grab_focus()
	Data.speak(_cur.say)

func _pick(b: Button, o: Dictionary) -> void:
	if _locked: return
	if o.ok:
		_locked = true
		for st in ["normal", "focus", "hover", "pressed"]: b.add_theme_stylebox_override(st, UI.box(Color("#9be89a")))
		_mark.texture = Icons.tex("tick")
		Sfx.play("right")
		Data.speak(PRAISE[randi() % PRAISE.size()])
		await get_tree().create_timer(1.1).timeout
		_i += 1
		if _i >= _qs.size():
			var tw := create_tween(); tw.tween_property(_panel, "modulate:a", 0.0, 0.2); await tw.finished
			finished.emit(misses); queue_free()
		else: _show()
	else:
		misses += 1
		b.disabled = true
		Sfx.play("nope")
		var x0 := b.position.x
		var tw := create_tween()
		for k in 4: tw.tween_property(b, "position:x", x0 + (2.0 if k % 2 == 0 else -2.0), 0.04)
		tw.tween_property(b, "position:x", x0, 0.04)
		for ch in _opts.get_children():
			if not ch.disabled: ch.grab_focus(); break
