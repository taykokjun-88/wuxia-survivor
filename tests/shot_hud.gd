extends Node
## 五套职业 HUD 框截图（紧凑 + 展开）。运行：SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot_hud.tscn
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
	var cases := [["fist", "chain_fist"], ["sword", "kuang_feng"], ["blade", "wuhu_blade"], ["spear", "yangjia_spear"], ["dugu", "dugu"]]
	for c in cases:
		var school: String = c[0]
		var starter: String = c[1]
		var sc := "sword" if school == "dugu" else school
		Save.create_character(sc)
		main._enter_town()
		main.hud.hide_chars()
		main.hud.hide_create()
		main._show_game(true)
		w.start_run(starter, "tashue", "black_wind", {})
		for i in 60:
			w.step(DT)
		for expanded in [false, true]:
			main.hud.hud_expanded = expanded
			main.hud.canvas.queue_redraw()
			await get_tree().create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/hud_%s_%s.png" % [dir, school, "exp" if expanded else "cmp"])
	get_tree().quit()
