extends Node
## Plays the Sanctuary by itself: tours the island, chops, digs, builds a pen, adds a sign, and watches an animal move in.
var main
const OUT := "/tmp/gshots/"
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Data.save = {"rescued": ["fox"], "gems": 0, "trails": {}, "read": false}
	run()
func tp(S: Sanct, x: int, y: int) -> void:
	S.pos = Vector2(x * 16 + 8, y * 16 + 12); S.cam.position = S.pos; S.auto_tgt = null
func run() -> void:
	await wait(0.8)
	main.start_sanct(); await wait(1.0)
	var S: Sanct = main.sanct
	await shot("s1_intro")
	S.ui.close_modal(); await wait(0.3)
	# tour
	var tour := {"n": [40, 20], "ne": [54, 26], "e": [62, 40], "se": [54, 54], "s": [40, 62], "sw": [26, 54], "w": [18, 40], "nw": [26, 26]}
	for k in tour:
		tp(S, tour[k][0], tour[k][1]); await wait(0.5); await shot("z_" + k)
		print("ZONE ", k, " -> ", S.zone)
	# gather: chop a tree
	tp(S, 40, 43); await wait(0.3)
	var found := Vector2i(-1, -1)
	for y in range(36, 52):
		for x in range(30, 50):
			if S.oname(y * 80 + x) == "tree" and found.x < 0: found = Vector2i(x, y)
	print("TREE at ", found)
	tp(S, found.x, found.y + 2); S.dir = 1; S.tool = 1
	var w0 := S.inv("wood")
	for i in 3: S.use_t = 0; S.act(found.x, found.y); await wait(0.1)
	print("WOOD ", w0, " -> ", S.inv("wood"), " sap=", S.inv("sapling"))
	await shot("s3_chopped")
	# dig a block and make a hole, fill bucket
	tp(S, 40, 52); S.tool = 2; S.use_t = 0; S.act(41, 52); await wait(0.2)
	print("DUG grass blocks ", S.inv("b_grass"), " tile=", S.gnd[52 * 80 + 41])
	# pen
	tp(S, 33, 47); S.tool = 4; S.fence_a = Vector2i(36, 44); S.fence_tap(44, 50)
	S.tool = 0
	print("FENCES ", S.fence_stock(), " gate=", S.oname(50 * 80 + 40))
	await wait(0.3); await shot("s4_pen")
	# sign inside the pen, pick fox
	S.Z.inv.sign = 1; S.item = "sign"; S.tool = 5; tp(S, 40, 52); S.use_t = 0; S._place(40, 47, 47 * 80 + 40, "none", 0, true, Vector2.ZERO, "meadow", null)
	await wait(0.3); await shot("s5_picker")
	S.ui.close_modal(false); S.busy = false
	var h := S.create_hab("fox", 40, 47)
	S.ui.open_pen(h); await wait(0.3); await shot("s6_pen_card")
	S.ui.close_modal()
	print("REQ ", h.ck.list.map(func(q): return "%s %d/%d %s" % [q.ic, q.have, q.need, q.ok]))
	# give it everything the fox needs
	for x in range(38, 44):
		for y in range(45, 47): S.set_ground(x, y, SD.G_LEAF)
	S.obj[46 * 80 + 43] = SD.o("cave")
	S.obj[45 * 80 + 38] = SD.o("bowl"); S.meta[45 * 80 + 38] = "bugs"; S.obj[45 * 80 + 38] = SD.o("bowlf"); S.port[45 * 80 + 38] = 5
	S.obj[46 * 80 + 39] = SD.o("flower")
	S.eval_t = 0
	await wait(1.5)
	var ck := S.eval_hab(h)
	print("REQ2 ", ck.list.map(func(q): return "%s %d/%d %s" % [q.ic, q.have, q.need, q.ok]), " arrived=", h.arrived, " happy=", ck.happy)
	tp(S, 40, 52); await wait(2.0); await shot("s7_arrived")
	S.ui.open_bag(); await wait(0.4); await shot("s8_bag")
	S.ui.close_modal(); S.ui.open_goals(); await wait(0.3); await shot("s9_goals")
	S.ui.close_modal(); S.ui.open_map(); await wait(0.3); await shot("s10_map")
	S.ui.close_modal()
	# tap to walk and tap to chop, like a touch screen would
	S.tool = 0; tp(S, 40, 52); await wait(0.3)
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true
	var vs := S.get_viewport_rect().size
	var tr := S.get_canvas_transform()
	ev.position = tr * (S.pos + Vector2(60, 20))
	var p0 := S.pos
	S._unhandled_input(ev); await wait(1.0)
	print("TAP walked ", p0, " -> ", S.pos)
	# frames per second
	var f0 := Engine.get_frames_drawn(); await wait(2.0)
	print("FPS ", (Engine.get_frames_drawn() - f0) / 2.0)
	# night
	S.Z.time = 190.0; await wait(1.0); await shot("s11_night")
	S.save(); print("SAVED ", Data.save.has("sanct"))
	print("DONE")
	get_tree().quit()
