extends Node
## Screenshot of a quiz with long answers and the title screen.
var main
func _ready() -> void:
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/gshots/q_title.png")
	Data.save = {"rescued": [], "gems": 0, "trails": {}, "read": false}
	main.start_chapter("1"); await get_tree().create_timer(1.0).timeout
	var long: Array = Data.qbank.filter(func(q): return q.q.begins_with("Why do we see lightning"))
	Quiz.open(main.level, Icons.baby(main.level.an), long + Data.questions(2, RandomNumberGenerator.new()))
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/gshots/q_long.png")
	get_tree().quit()
