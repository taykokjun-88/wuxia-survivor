extends Node
## 八卦阵截图。运行：SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot_huashan.tscn
const DT := 1.0 / 60.0
var main: Node
var w: GameWorld


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	Net.api_url = ""
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)
	w = main.world
	await get_tree().process_frame
	Save.create_character("fist")
	main._enter_town()
	main.hud.hide_chars()
	main.hud.hide_create()
	main._show_game(true)
	w.start_run("chain_fist", "tashue", "huashan", {})
	w.god = true
	for i in int(15.0 / DT):
		w.pending_levels = 0
		w.step(DT)
	w.player_pos = Vector2(-300, 120)
	w.hs_shout_t = 0.0
	for i in 5:
		w.step(DT)
	await get_tree().create_timer(5.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/huashan.png" % dir)
	get_tree().quit()
