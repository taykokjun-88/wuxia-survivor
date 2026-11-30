extends Node
## 八卦阵截图。运行：SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot_ymally.tscn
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
	w.start_run("chain_fist", "tashue", "yanmen", {})
	w.god = true
	w.time = 100.0
	var fin := w._spawn_enemy("ym_boss", w.player_pos + Vector2(380, 0))
	fin.is_boss = true
	fin.is_final = true
	w.bosses.append(fin)
	w.boss_spawned = true
	w._trigger_yanmen_phase2(fin)
	for i in int(40.0 / DT):
		w.step(DT)
	w.ym_hazards.clear()
	w.ym_hazards.append({"kind": "rolling_log", "start": w.player_pos + Vector2(-380, 40), "dir": Vector2.RIGHT, "len": 760.0, "hw": 46.0, "warn": 2.4, "roll_dur": 1.1, "t": 0.2, "hit_done": false})
	w.ym_hazard_cd = 999.0
	w.invuln = 99.0
	for i in 40:
		w.step(DT)
	await get_tree().create_timer(6.0).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ymfx_log.png" % dir)
	get_tree().quit()
