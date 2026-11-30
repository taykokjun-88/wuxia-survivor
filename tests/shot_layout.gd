extends Node
## 固定地图截图。运行：SHOT_DIR=/tmp/shots MAP=black_wind xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot_layout.tscn
## 在出生点、寨门、内墙口、靠边处各截一张（POINTS 环境变量可改：x,y;x,y）
const DT := 1.0 / 60.0
var main: Node
var w: GameWorld


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var map_id := OS.get_environment("MAP") if OS.get_environment("MAP") != "" else "black_wind"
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
	w.start_run("chain_fist", "tashue", map_id, {})
	w.god = true
	var pts: Array = []
	var spec := OS.get_environment("POINTS")
	if spec == "":
		spec = "0,250;0,1500;-700,-1150;-1400,-300;2150,900"
	for p in spec.split(";"):
		var xy := p.split(",")
		pts.append(Vector2(float(xy[0]), float(xy[1])))
	var i := 0
	for p in pts:
		w.player_pos = p
		w.enemies.clear()
		for k in 6:
			w.step(DT)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/layout_%s_%d.png" % [dir, map_id, i])
		i += 1
	get_tree().quit()
