extends Node
## Screenshots of several landscapes, to check the look.
var main
const OUT := "/tmp/gshots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Data.save = {"rescued": [], "gems": 0, "trails": {}, "read": false}
	run()

func run() -> void:
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "v_title.png")
	for bid in ["amazon", "arctic", "savanna", "ocean", "jungle", "desert", "volcano", "orchard", "sett"]:
		main._clear()
		var lv := Level.new()
		lv.bid = bid; lv.seed = 1234; lv.st = {}
		lv.meta = {"idx": 2, "total": 10, "ch": "1"}
		lv.hud = Hud.new(); lv.add_child(lv.hud)
		main.level = lv; main.add_child(lv)
		await get_tree().create_timer(0.4).timeout
		lv.P.position.x = 300.0; lv.P.position.y = lv.gy(300.0)
		Input.action_press("right"); await get_tree().create_timer(1.6).timeout; Input.action_release("right")
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + "v_" + bid + ".png")
		print("VIEW ", bid, " fps=", Engine.get_frames_per_second())
	get_tree().quit()
