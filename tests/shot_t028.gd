extends Node
## 临时截图（只在截图分支上）：T028 对话框 / 赤焰巅新墙 / 镇坛护体 / 结算页。参数 -- portrait 拍竖屏。
const DT := 1.0 / 60.0
var main: Node
var w: GameWorld
var dir := ""


func _ready() -> void:
	dir = OS.get_environment("SHOT_DIR")
	Net.api_url = ""
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.set_physics_process(false)
	w = main.world
	await _frames(3)
	var portrait := OS.get_cmdline_user_args().has("portrait")
	main.hud.hide_auth()
	main.hud.hide_chars()
	Save.create_character("fist")
	main._enter_town()
	await _frames(5)
	main.town.visible = false
	main._show_game(true)
	main.state = main.State.PLAY
	if portrait:
		main.guard.touch_seen = true
		main.touch.touch_seen = true
	_start("black_wind", 5.0)
	var boss: Enemy = w._spawn_enemy("boss", w.player_pos + Vector2(260, -60))
	boss.is_boss = true
	boss.is_final = true
	boss.boss_name = "黑风铁锅王"
	boss.max_hp = 50000.0
	boss.hp = 31000.0
	boss.guard_max = 9000.0
	boss.guard = 6000.0
	w.bosses.append(boss)
	w._rebuild_grid()
	main.hud.clear_banter()
	main.hud.push_banter("江湖奇遇 · 游蛇无伤", "单局破尽三名头目罡气且毫发无伤！身法已具游蛇之灵，回竹溪村寻茶馆老包可获传「游蛇巧步」！", "res://assets/town/npc/sage.png", Color("#ffe47a"))
	if portrait:
		await _frames(12)
		await _snap("dlg_portrait")
		get_tree().quit()
		return
	await _shot("dlg_landscape")
	main.guard.touch_seen = false
	main.touch.touch_seen = true
	main.touch.keyboard_seen = false
	main.hud.clear_banter()
	await _frames(2)
	GameHud.touch_mode = true
	main.hud.push_banter("黑风铁锅王", "来得正好！老子这口铁锅，今天正缺一味下锅的少侠！", "res://assets/maps/black_wind/portrait_boss.png", Color("#ffd88a"))
	await _shot("dlg_touch")
	main.touch.touch_seen = false
	main.hud.clear_banter()
	main.hud.show_boss_intro("黑风铁锅王", "黑风寨 · 守关首领", "res://assets/maps/black_wind/portrait_boss.png", "来得正好！老子这口铁锅，今天正缺一味下锅的少侠！", 9.0)
	await _frames(40)
	await _snap("boss_intro")
	main.hud.hide_boss_intro()
	main.hud.clear_banter()
	# 赤焰巅：四面墙、四角之一、拒马
	_start("guangming", 5.0)
	for it in [["gm_south_chevaux", Vector2(-420, 1290)], ["gm_south_gate", Vector2(0, 1230)], ["gm_north_wall", Vector2(-420, -1330)],
			["gm_west_gate", Vector2(-1330, 0)], ["gm_east_wall", Vector2(1330, 560)], ["gm_corner_nw", Vector2(-1330, -1340)], ["gm_corner_se", Vector2(1330, 940)]]:
		w.player_pos = it[1]
		w.enemies.clear()
		main.hud.clear_banter()
		await _shot(str(it[0]))
	# 奇遇：镇坛护体
	_start("black_wind", 200.0)
	w.enemies.clear()
	w._spawn_qiyu("dragon")
	w.player_pos = (w.qiyu["pos"] as Vector2) + Vector2(-210, 40)
	main.hud.clear_banter()
	await _shot("qiyu_ward")
	# 胜利收尾
	_start("black_wind", 620.0)
	w.enemies.clear()
	main.hud.clear_banter()
	var fb: Enemy = w._spawn_enemy("boss", w.player_pos + Vector2(190, -70))
	fb.is_boss = true
	fb.is_final = true
	fb.boss_name = "黑风铁锅王"
	fb.hp = 1.0
	w.bosses.append(fb)
	w._rebuild_grid()
	w.damage_enemy(fb, 1.0e9, Vector2.ZERO)
	for i in 200:
		main._physics_process(DT)
		if i % 10 == 0:
			await get_tree().process_frame
	await _shot("victory_epilogue")
	main.hud.hide_epilogue()
	# 结算页伤害构成
	_start("black_wind", 400.0)
	w.skill_dmg = {"chain_fist": 91000.0, "ult": 42000.0, "brazier": 9000.0, "qinggong": 7000.0, "u_thunder": 5000.0, "thorns": 3000.0}
	main.state = main.State.END
	main.hud.show_end(false)
	await _frames(10)
	await _snap("end_damage")
	get_tree().quit()


func _start(map_id: String, at_time: float) -> void:
	w.god = true
	w.start_run("chain_fist", "tashue", map_id)
	main.state = main.State.PLAY
	w.time = at_time
	w.qiyu_next_t = 1.0e9


func _shot(name: String) -> void:
	w.queue_redraw()
	await _frames(4)
	w.queue_redraw()
	await _frames(1)
	await _snap(name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("saved ", name)
