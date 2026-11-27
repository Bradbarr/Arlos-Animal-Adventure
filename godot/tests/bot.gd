extends Node
## Plays the game by itself to check it works: walks, jumps, finds the baby, answers the questions, opens the gate.
var main
const OUT := "/tmp/gshots/"

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Data.save = {"rescued": [], "gems": 0, "trails": {}, "read": false}
	run()

func run() -> void:
	await wait(1.0); await shot("1_title")
	main.start_chapter("1"); await wait(1.2)
	var L: Level = main.level
	print("LEVEL ", L.bid, " N=", L.W.N, " plats=", L.W.plats.size(), " spots=", L.W.spots.size(), " gems=", L.W.gems.size(), " signs=", L.W.qs.size(), " clues=", L.W.clues.size())
	await shot("2_start")
	# walk right and jump over things
	Input.action_press("right"); var x0 := L.P.position.x
	for i in 12:
		await wait(0.25)
		Input.action_press("jump"); await wait(0.12); Input.action_release("jump")
	await shot("3_walking"); Input.action_release("right")
	print("WALKED ", x0, " -> ", L.P.position.x, " on_ground=", L.P.on_ground)
	# a Ranger Sign
	var q: Dictionary = L.W.qs[0]
	L.P.position = Vector2(q.x - 4, L.gy(q.x)); L.P.vx = 0; await wait(0.4)
	print("near_sign ", L.near_sign != null)
	L._search_pressed(); await wait(0.5); await shot("4_sign")
	await answer_quiz(L, "sign")
	print("gems after sign ", Data.save.gems)
	# search a decoy / empty spot, then the baby
	for s in L.W.spots:
		if s.content != "baby":
			L.P.position = Vector2(s.x, L.gy(s.x)); L.P.vx = 0; await wait(0.2); L._search(s); await wait(0.9); await shot("5_decoy"); break
	var sp = L.baby_spot()
	L.P.position = Vector2(sp.x - 30, L.gy(sp.x)); L.P.vx = 0; await wait(1.0); await shot("6_peek")
	L.P.position = Vector2(sp.x, L.gy(sp.x)); L.P.vx = 0; await wait(0.3)
	L.hint(); await wait(0.6); await shot("6b_hint")
	L._search(sp); await wait(1.0); await shot("7_found")
	print("status ", L.st.status, " carrying=", L.P.carrying)
	# the locked gate
	L.P.position = Vector2(L.gate_x() - 40, L.gy(L.gate_x() - 40)); Input.action_press("right"); await wait(1.2); Input.action_release("right"); await shot("8_gate_locked")
	print("blocked at gate: x=", L.P.position.x, " gate=", L.gate_x())
	# the tent and three questions
	L.P.position = Vector2(L.tent_x() - 20, L.gy(L.tent_x())); Input.action_press("right"); await wait(0.5); Input.action_release("right"); await wait(0.5)
	await shot("9_quiz")
	await answer_quiz(L, "tent")
	await wait(0.6); await shot("10_safe")
	await wait(2.2); await shot("10b_card")
	await wait(8.0)
	print("status ", L.st.status, " gate_open=", L.st.gate_open, " stars=", L.st.stars, " rescued=", Data.save.rescued)
	L.P.position = Vector2(L.gate_x() - 40, L.gy(L.gate_x() - 40)); Input.action_press("right"); await wait(2.6); Input.action_release("right")
	await wait(2.5)
	print("NEXT LEVEL ", main.level.bid if main.level else "none", " idx=", main.level.meta.idx if main.level else -1)
	await shot("11_next")
	get_tree().quit()

func answer_quiz(L: Level, kind: String) -> void:
	await wait(0.3)
	var z: Quiz = null
	for c in L.get_children(): if c is Quiz: z = c
	if z == null: print("NO QUIZ"); return
	var n := 0
	while is_instance_valid(z) and n < 6:
		n += 1
		var q = z._cur
		var ok_t: String = ""
		for o in q.opts: if o.ok: ok_t = o.t
		if kind == "tent" and n == 1:   # get one wrong on purpose
			for b in z._opts.get_children():
				if b.text != ok_t: b.pressed.emit(); break
			await wait(0.3); await shot("9b_wrong")
		for b in z._opts.get_children():
			if b.text == ok_t and not b.disabled: b.pressed.emit(); break
		await wait(1.6)
