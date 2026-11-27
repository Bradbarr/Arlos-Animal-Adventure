extends Node2D
## The title backdrop: the same layered sky and hills as the landscapes, a meadow,
## and a calm parade of animals wandering past.
var main
var B: Dictionary
var t := 0.0
var cam_x := 0.0
var _walkers: Array = []
var _sky: Node2D

func ground_line() -> float: return get_viewport_rect().size.y - 40.0

func _ready() -> void:
	B = Data.biomes["wildmeadow"] if Data.biomes.has("wildmeadow") else Data.biomes.values()[0]
	_sky = Node2D.new(); _sky.set_script(load("res://scripts/sky.gd")); _sky.lv = self; add_child(_sky)
	_sky.show_behind_parent = true
	var ids: Array = Data.ids.duplicate(); ids.shuffle()
	for i in 9:
		_walkers.append({"id": ids[i], "x": randf() * 560.0 - 40.0, "sp": randf_range(10, 18), "baby": randf() < 0.4})

func _process(dt: float) -> void:
	t += dt; cam_x += dt * 6.0
	for w in _walkers:
		w.x += w.sp * dt
		if w.x > 540: w.x = -50.0
	_sky.queue_redraw(); queue_redraw()

func _draw() -> void:
	var vs := get_viewport_rect().size
	var gy := ground_line()
	var top := Data.tile_side("wildmeadow" if Data.biomes.has("wildmeadow") else Data.biomes.keys()[0])
	var under := Data.tile_under("wildmeadow" if Data.biomes.has("wildmeadow") else Data.biomes.keys()[0])
	var x := 0.0
	while x < vs.x:
		draw_texture(top, Vector2(x, gy)); draw_texture(under, Vector2(x, gy + 16)); draw_texture(under, Vector2(x, gy + 32))
		x += 16.0
	for k in 4: draw_rect(Rect2(0, gy + 16 + k * 8, vs.x, 8), Color(0, 0, 0, 0.06 + k * 0.06))
	for i in int(vs.x / 3):
		var bx := i * 3.0 + fmod(i * 7.3, 2.0)
		var lean := roundf(sin(t * 1.5 + bx * 0.08) * 0.8)
		draw_rect(Rect2(bx, gy - 2, 1, 2), Color("#3f9a3a")); draw_rect(Rect2(bx + lean, gy - 3, 1, 1), Color("#8fe070"))
	for w in _walkers:
		var f := 2 + int(t * 6 + w.x) % 2
		var tex := Data.animal(w.id, w.baby, f)
		draw_rect(Rect2(w.x - 8, gy + 7, 16, 2), Color(0, 0, 0, 0.18))
		draw_texture(tex, Vector2(w.x, gy + 8) - Data.ANIMAL_ORIGIN)
